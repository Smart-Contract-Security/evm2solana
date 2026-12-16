// SPDX-License-Identifier: MIT OR Apache-2.0

import {TypeCasts} from "../../libs/TypeCasts.sol";

abstract contract TokenRouter {
    using TypeCasts for bytes32;
    using TypeCasts for address;

    event SentTransferRemote(
        uint32 indexed destination,
        bytes32 indexed recipient,
        uint256 amountOrId
    );

    event ReceivedTransferRemote(
        uint32 indexed origin,
        bytes32 indexed recipient,
        uint256 amountOrId
    );

    uint256 public immutable scaleNumerator;
    uint256 public immutable scaleDenominator;

    event FeeRecipientSet(address feeRecipient);
    event FeeHookSet(address feeHook);

    address private _owner;
    address private _mailbox;
    address private _hook;
    mapping(uint32 => uint256) public destinationGas;

    struct Quote {
        address token;
        uint256 amount;
    }

    modifier onlyOwner() {
        require(msg.sender == _owner, "not owner");
        _;
    }

    constructor(
        uint256 _scaleNumerator,
        uint256 _scaleDenominator,
        address _mailbox
    ) {
        require(_scaleNumerator > 0 && _scaleDenominator > 0, "invalid scale");
        scaleNumerator = _scaleNumerator;
        scaleDenominator = _scaleDenominator;
        _owner = msg.sender;
        _mailbox = _mailbox;
    }

    function token() public view virtual returns (address);

    function quoteTransferRemote(
        uint32 _destination,
        bytes32 _recipient,
        uint256 _amount
    ) external view virtual returns (Quote[] memory quotes) {
        address _feeToken = feeToken();
        quotes = new Quote[](3);
        quotes[0] = Quote({
            token: _feeToken,
            amount: _quoteGasPayment(
                _destination,
                _recipient,
                _amount,
                _feeToken
            )
        });
        (, uint256 feeAmount) = _feeRecipientAndAmount(
            _destination,
            _recipient,
            _amount
        );
        quotes[1] = Quote({token: token(), amount: _amount + feeAmount});
        quotes[2] = Quote({
            token: token(),
            amount: _externalFeeAmount(_destination, _recipient, _amount)
        });
    }

    function transferRemote(
        uint32 _destination,
        bytes32 _recipient,
        uint256 _amount
    ) public payable virtual returns (bytes32 messageId) {
        return _transferRemote(_destination, _recipient, _amount);
    }

    function _transferRemote(
        uint32 _destination,
        bytes32 _recipient,
        uint256 _amount
    ) internal virtual returns (bytes32 messageId) {
        address _feeHook = feeHook();
        address _feeToken = feeToken();

        (, uint256 remainingNativeValue) = _calculateFeesAndCharge(
            _destination,
            _recipient,
            _amount,
            msg.value,
            _feeHook
        );

        uint256 scaledAmount = _outboundAmount(_amount);

        bytes memory _tokenMessage = _formatTokenMessage(
            _recipient,
            scaledAmount
        );

        messageId = _emitAndDispatch(
            _destination,
            _recipient,
            scaledAmount,
            remainingNativeValue,
            _tokenMessage,
            _feeToken
        );
    }

    function _calculateFeesAndCharge(
        uint32 _destination,
        bytes32 _recipient,
        uint256 _amount,
        uint256 _msgValue,
        address _feeHook
    ) internal returns (uint256 externalFee, uint256 remainingNativeValue) {
        (address _feeRecipient, uint256 feeAmount) = _feeRecipientAndAmount(
            _destination,
            _recipient,
            _amount
        );
        externalFee = _externalFeeAmount(_destination, _recipient, _amount);
        uint256 charge = _amount + feeAmount + externalFee;

        address _token = token();

        if (_feeHook != address(0)) {
            uint256 hookFee = _quoteGasPayment(
                _destination,
                _recipient,
                _amount,
                _token
            );

            if (_token != address(this)) {
                charge += hookFee;
            } else {
                _transferFromSender(hookFee);
            }

            _approve(_feeHook, hookFee);
        }

        _transferFromSender(charge);

        if (feeAmount > 0) {
            _transferFee(_feeRecipient, feeAmount);
        }

        remainingNativeValue = _token != address(0)
            ? _msgValue
            : _msgValue - charge;
    }

    function _calculateFeesAndCharge(
        uint32 _destination,
        bytes32 _recipient,
        uint256 _amount,
        uint256 _msgValue
    ) internal returns (uint256 externalFee, uint256 remainingNativeValue) {
        return
            _calculateFeesAndCharge(
                _destination,
                _recipient,
                _amount,
                _msgValue,
                feeHook()
            );
    }

    function _emitAndDispatch(
        uint32 _destination,
        bytes32 _recipient,
        uint256 _amount,
        uint256 _messageDispatchValue,
        bytes memory _tokenMessage,
        address _feeToken
    ) internal returns (bytes32 messageId) {
        emit SentTransferRemote(_destination, _recipient, _amount);

        messageId = _Router_dispatch(
            _destination,
            _messageDispatchValue,
            _tokenMessage,
            _generateHookMetadata(_destination, _feeToken),
            _hook
        );
    }

    function _emitAndDispatch(
        uint32 _destination,
        bytes32 _recipient,
        uint256 _amount,
        uint256 _messageDispatchValue,
        bytes memory _tokenMessage
    ) internal returns (bytes32 messageId) {
        address _feeToken = feeToken();
        return
            _emitAndDispatch(
                _destination,
                _recipient,
                _amount,
                _messageDispatchValue,
                _tokenMessage,
                _feeToken
            );
    }

    function setFeeRecipient(address recipient) public onlyOwner {
        require(recipient != address(this), "invalid recipient");
        _feeRecipient = recipient;
        emit FeeRecipientSet(recipient);
    }

    address private _feeRecipient;

    function feeRecipient() public view virtual returns (address) {
        return _feeRecipient;
    }

    function _TokenRouter_initialize(address _feeHook) internal {
        _setFeeHook(_feeHook);
    }

    function setFeeHook(address _feeHook) external onlyOwner {
        _setFeeHook(_feeHook);
    }

    function _setFeeHook(address _feeHook) internal {
        if (_feeHook != address(0)) {
            require(token() != address(0), "invalid token");
        }
        _hook = _feeHook;
        emit FeeHookSet(_feeHook);
    }

    function feeHook() public view returns (address) {
        return _hook;
    }

    function feeToken() public view returns (address) {
        return feeHook() != address(0) ? token() : address(0);
    }

    function _externalFeeAmount(
        uint32,
        bytes32,
        uint256
    ) internal view virtual returns (uint256 feeAmount) {
        return 0;
    }

    function _feeRecipientAndAmount(
        uint32 _destination,
        bytes32 _recipient,
        uint256 _amount
    ) internal view returns (address _feeRecipient, uint256 feeAmount) {
        _feeRecipient = feeRecipient();
        if (_feeRecipient == address(0)) {
            return (_feeRecipient, 0);
        }

        Quote[] memory quotes = _quoteTransferRemoteFromFeeRecipient(
            _feeRecipient,
            _destination,
            _recipient,
            _amount
        );
        if (quotes.length == 0) {
            return (_feeRecipient, 0);
        }

        require(quotes.length == 1 && quotes[0].token == token(), "invalid quote");
        feeAmount = quotes[0].amount;
    }

    function _quoteTransferRemoteFromFeeRecipient(
        address _feeRecipient,
        uint32 _destination,
        bytes32 _recipient,
        uint256 _amount
    ) internal view returns (Quote[] memory) {
        // This is a simplified version - in a real implementation this would
        // make an external call to the fee recipient contract
        Quote[] memory quotes = new Quote[](0);
        return quotes;
    }

    function _quoteGasPayment(
        uint32 _destination,
        bytes32 _recipient,
        uint256 _amount,
        address _feeToken
    ) internal view virtual returns (uint256) {
        return
            _Router_quoteDispatch(
                _destination,
                _formatTokenMessage(_recipient, _outboundAmount(_amount)),
                _generateHookMetadata(_destination, _feeToken),
                _hook
            );
    }

    function _generateHookMetadata(
        uint32 _destination,
        address _feeToken
    ) internal view returns (bytes memory) {
        uint256 gasLimit = destinationGas[_destination];
        return _formatHookMetadata(gasLimit, _feeToken);
    }

    function _formatTokenMessage(
        bytes32 _recipient,
        uint256 _amount
    ) internal pure returns (bytes memory) {
        bytes memory message = new bytes(64);
        for (uint256 i = 0; i < 32; i++) {
            message[i] = bytes1(uint8(uint256(_recipient) >> (8 * (31 - i))));
        }
        for (uint256 i = 0; i < 32; i++) {
            message[32 + i] = bytes1(uint8(_amount >> (8 * (31 - i))));
        }
        return message;
    }

    function _formatHookMetadata(
        uint256 _gasLimit,
        address _feeToken
    ) internal pure returns (bytes memory) {
        bytes memory metadata = new bytes(64);
        for (uint256 i = 0; i < 32; i++) {
            metadata[i] = bytes1(uint8(_gasLimit >> (8 * (31 - i))));
        }
        for (uint256 i = 0; i < 32; i++) {
            metadata[32 + i] = bytes1(
                uint8(uint160(_feeToken) >> (8 * (31 - i)))
            );
        }
        return metadata;
    }

    function _transferFromSender(uint256 _amountOrId) internal virtual;

    function _transferTo(
        address _recipient,
        uint256 _amountOrId
    ) internal virtual;

    function _transferFee(
        address _recipient,
        uint256 _amount
    ) internal virtual {
        _transferTo(_recipient, _amount);
    }

    function _outboundAmount(
        uint256 _localAmount
    ) internal view virtual returns (uint256 _messageAmount) {
        _messageAmount = (_localAmount * scaleNumerator) / scaleDenominator;
    }

    function _inboundAmount(
        uint256 _messageAmount
    ) internal view virtual returns (uint256 _localAmount) {
        _localAmount = (_messageAmount * scaleDenominator) / scaleNumerator;
    }

    function _handle(
        uint32 _origin,
        bytes32,
        bytes calldata _message
    ) internal virtual {
        bytes32 recipient = _extractRecipient(_message);
        uint256 amount = _extractAmount(_message);

        emit ReceivedTransferRemote(_origin, recipient, amount);

        _transferTo(recipient.bytes32ToAddress(), _inboundAmount(amount));
    }

    function _extractRecipient(
        bytes memory _message
    ) internal pure returns (bytes32) {
        bytes32 recipient;
        for (uint256 i = 0; i < 32; i++) {
            recipient |= bytes32(uint256(uint8(_message[i])) << (8 * (31 - i)));
        }
        return recipient;
    }

    function _extractAmount(
        bytes memory _message
    ) internal pure returns (uint256) {
        uint256 amount;
        for (uint256 i = 0; i < 32; i++) {
            amount |= uint256(uint8(_message[32 + i])) << (8 * (31 - i));
        }
        return amount;
    }

    function _Router_dispatch(
        uint32 _destination,
        uint256 _value,
        bytes memory _message,
        bytes memory _hookMetadata,
        address _hook
    ) internal virtual returns (bytes32 messageId);

    function _Router_quoteDispatch(
        uint32 _destination,
        bytes memory _message,
        bytes memory _hookMetadata,
        address _hook
    ) internal view virtual returns (uint256);

    function _approve(address spender, uint256 amount) internal virtual;

    function _setMailbox(address _newMailbox) internal {
        _mailbox = _newMailbox;
    }

    function mailbox() public view returns (address) {
        return _mailbox;
    }

    function setDestinationGas(
        uint32 _destination,
        uint256 _gas
    ) external onlyOwner {
        destinationGas[_destination] = _gas;
    }
}