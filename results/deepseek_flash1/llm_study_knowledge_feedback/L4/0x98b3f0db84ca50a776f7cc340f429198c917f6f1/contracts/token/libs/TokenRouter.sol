// SPDX-License-Identifier: MIT OR Apache-2.0

import {TypeCasts} from "../../libs/TypeCasts.sol";
import {TokenMessage} from "./TokenMessage.sol";
import {Quotes} from "./Quotes.sol";
import {StandardHookMetadata} from "../../hooks/libs/StandardHookMetadata.sol";

abstract contract TokenRouter {
    using TypeCasts for bytes32;
    using TypeCasts for address;
    using TokenMessage for bytes;
    using StandardHookMetadata for bytes;
    using Quotes for Quote[];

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

    address public owner;
    address public hook;
    mapping(uint32 => uint256) public destinationGas;

    bytes32 private constant FEE_RECIPIENT_SLOT =
        keccak256("FungibleTokenRouter.feeRecipient");
    bytes32 private constant FEE_HOOK_SLOT = keccak256("TokenRouter.feeHook");

    event FeeRecipientSet(address feeRecipient);
    event FeeHookSet(address feeHook);

    modifier onlyOwner() {
        require(msg.sender == owner, "only owner");
        _;
    }

    constructor(
        uint256 _scaleNumerator,
        uint256 _scaleDenominator,
        address _mailbox
    ) {
        require(
            _scaleNumerator > 0 && _scaleDenominator > 0,
            "TokenRouter: scale cannot be 0"
        );
        scaleNumerator = _scaleNumerator;
        scaleDenominator = _scaleDenominator;
        owner = msg.sender;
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

        bytes memory _tokenMessage = TokenMessage.format(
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
                // Transfer hook fee from sender
                _transferFromSender(hookFee);
            }

            // Approve fee hook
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
            address(hook)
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
        require(recipient != address(this), "Fee recipient cannot be self");
        _setStorageAddress(FEE_RECIPIENT_SLOT, recipient);
        emit FeeRecipientSet(recipient);
    }

    function feeRecipient() public view virtual returns (address) {
        return _getStorageAddress(FEE_RECIPIENT_SLOT);
    }

    function _TokenRouter_initialize(address _feeHook) internal {
        _setFeeHook(_feeHook);
    }

    function setFeeHook(address _feeHook) external onlyOwner {
        _setFeeHook(_feeHook);
    }

    function _setFeeHook(address _feeHook) internal {
        if (_feeHook != address(0)) {
            require(
                token() != address(0),
                "TokenRouter: fee hook requires ERC20 token"
            );
        }
        _setStorageAddress(FEE_HOOK_SLOT, _feeHook);
        emit FeeHookSet(_feeHook);
    }

    function feeHook() public view returns (address) {
        return _getStorageAddress(FEE_HOOK_SLOT);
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

        Quote[] memory quotes = ITokenFee(_feeRecipient).quoteTransferRemote(
            _destination,
            _recipient,
            _amount
        );
        if (quotes.length == 0) {
            return (_feeRecipient, 0);
        }

        require(
            quotes.length == 1 && quotes[0].token == token(),
            "FungibleTokenRouter: fee must match token"
        );
        feeAmount = quotes[0].amount;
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
                TokenMessage.format(_recipient, _outboundAmount(_amount)),
                _generateHookMetadata(_destination, _feeToken),
                address(hook)
            );
    }

    function _generateHookMetadata(
        uint32 _destination,
        address _feeToken
    ) internal view returns (bytes memory) {
        uint256 gasLimit = destinationGas[_destination];
        return
            StandardHookMetadata.formatWithFeeToken(
                0,
                gasLimit,
                msg.sender,
                _feeToken
            );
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
        bytes32 recipient = _message.recipient();
        uint256 amount = _message.amount();

        emit ReceivedTransferRemote(_origin, recipient, amount);

        _transferTo(recipient.bytes32ToAddress(), _inboundAmount(amount));
    }

    // Storage slot helpers
    function _getStorageAddress(bytes32 slot) internal view returns (address) {
        bytes32 value;
        assembly {
            value := sload(slot)
        }
        return address(uint160(uint256(value)));
    }

    function _setStorageAddress(bytes32 slot, address value) internal {
        bytes32 val = bytes32(uint256(uint160(value)));
        assembly {
            sstore(slot, val)
        }
    }

    // Router dispatch functions (to be implemented by derived contracts)
    function _Router_dispatch(
        uint32 _destination,
        uint256 _value,
        bytes memory _message,
        bytes memory _hookMetadata,
        address _hook
    ) internal virtual returns (bytes32);

    function _Router_quoteDispatch(
        uint32 _destination,
        bytes memory _message,
        bytes memory _hookMetadata,
        address _hook
    ) internal view virtual returns (uint256);

    // Approval helper
    function _approve(address spender, uint256 amount) internal virtual;
}

struct Quote {
    address token;
    uint256 amount;
}