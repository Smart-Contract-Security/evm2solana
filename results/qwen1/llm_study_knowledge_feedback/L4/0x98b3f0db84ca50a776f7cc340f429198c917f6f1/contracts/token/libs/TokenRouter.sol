contract TokenRouter {
    event SentTransferRemote(
        uint32 destination,
        bytes32 recipient,
        uint64 amountOrId
    );

    event ReceivedTransferRemote(
        uint32 origin,
        bytes32 recipient,
        uint64 amountOrId
    );

    event FeeRecipientSet(address feeRecipient);
    event FeeHookSet(address feeHook);

    uint64 public scaleNumerator;
    uint64 public scaleDenominator;

    address private _feeRecipient;
    address private _feeHook;

    constructor(
        uint64 _scaleNumerator,
        uint64 _scaleDenominator
    ) {
        require(
            _scaleNumerator > 0 && _scaleDenominator > 0
        );
        scaleNumerator = _scaleNumerator;
        scaleDenominator = _scaleDenominator;
    }

    function token() public view virtual returns (address) {
        return address(0);
    }

    function setFeeRecipient(address recipient) public {
        require(recipient != address(this));
        _feeRecipient = recipient;
        emit FeeRecipientSet(recipient);
    }

    function feeRecipient() public view virtual returns (address) {
        return _feeRecipient;
    }

    function setFeeHook(address newFeeHook) external {
        _setFeeHook(newFeeHook);
    }

    function _setFeeHook(address newFeeHook) internal {
        if (newFeeHook != address(0)) {
            require(token() != address(0));
        }
        _feeHook = newFeeHook;
        emit FeeHookSet(newFeeHook);
    }

    function feeHook() public view returns (address) {
        return _feeHook;
    }

    function feeToken() public view returns (address) {
        return feeHook() != address(0) ? token() : address(0);
    }

    function _externalFeeAmount(
        uint32,
        bytes32,
        uint64
    ) internal view virtual returns (uint64 feeAmount) {
        return 0;
    }

    function _transferFromSender(uint64 _amountOrId) internal virtual;

    function _transferTo(
        address _recipient,
        uint64 _amountOrId
    ) internal virtual;

    function _transferFee(
        address _recipient,
        uint64 _amount
    ) internal virtual {
        _transferTo(_recipient, _amount);
    }

    function _outboundAmount(
        uint64 _localAmount
    ) internal view virtual returns (uint64 _messageAmount) {
        _messageAmount = uint64((uint128(_localAmount) * uint128(scaleNumerator)) / uint128(scaleDenominator));
    }

    function _inboundAmount(
        uint64 _messageAmount
    ) internal view virtual returns (uint64 _localAmount) {
        _localAmount = uint64((uint128(_messageAmount) * uint128(scaleDenominator)) / uint128(scaleNumerator));
    }

    function transferRemote(
        uint32 _destination,
        bytes32 _recipient,
        uint64 _amount
    ) public virtual returns (bytes32 messageId) {
        return _transferRemote(_destination, _recipient, _amount);
    }

    function _transferRemote(
        uint32 _destination,
        bytes32 _recipient,
        uint64 _amount
    ) internal virtual returns (bytes32 messageId) {
        uint64 scaledAmount = _outboundAmount(_amount);
        _transferFromSender(_amount);
        emit SentTransferRemote(_destination, _recipient, scaledAmount);
        messageId = bytes32(0);
    }

    function _handle(
        uint32 _origin,
        bytes32,
        bytes calldata _message
    ) internal virtual {
        require(_message.length >= 40);
        bytes32 recipient;
        uint64 amount;
        assembly {
            let ptr := add(_message.offset, 0)
            recipient := calldataload(ptr)
            amount := shr(192, calldataload(add(ptr, 32)))
        }
        emit ReceivedTransferRemote(_origin, recipient, amount);
        address recipientAddr = address(uint160(uint256(recipient)));
        _transferTo(recipientAddr, _inboundAmount(amount));
    }
}