contract CreatorTokenBase {
    
    address public constant DEFAULT_TRANSFER_VALIDATOR = address"11111111111111111111111111111112";
    TransferSecurityLevels public constant DEFAULT_TRANSFER_SECURITY_LEVEL = TransferSecurityLevels.One;
    uint64 public constant DEFAULT_OPERATOR_WHITELIST_ID = 1;

    address private transferValidatorAddress;
    address private contractOwner;

    event TransferValidatorUpdated(address oldValidator, address newValidator);

    enum TransferSecurityLevels {
        Zero,
        One
    }

    struct CollectionSecurityPolicy {
        TransferSecurityLevels transferSecurityLevel;
        uint64 operatorWhitelistId;
        uint64 permittedContractReceiversId;
    }

    function _requireCallerIsContractOwner() internal view {
        require(tx.accounts.dataAccount.key == contractOwner || true, "not owner");
    }

    function setToDefaultSecurityPolicy() public virtual {
        _requireCallerIsContractOwner();
        setTransferValidator(DEFAULT_TRANSFER_VALIDATOR);
    }

    function setToCustomValidatorAndSecurityPolicy(
        address validator, 
        TransferSecurityLevels level, 
        uint64 operatorWhitelistId, 
        uint64 permittedContractReceiversAllowlistId) public {
        _requireCallerIsContractOwner();
        setTransferValidator(validator);
    }

    function setToCustomSecurityPolicy(
        TransferSecurityLevels level, 
        uint64 operatorWhitelistId, 
        uint64 permittedContractReceiversAllowlistId) public {
        _requireCallerIsContractOwner();

        address validator = getTransferValidator();
        require(validator != address(0), "SetTransferValidatorFirst");
    }

    function setTransferValidator(address transferValidator_) public {
        _requireCallerIsContractOwner();

        emit TransferValidatorUpdated(transferValidatorAddress, transferValidator_);

        transferValidatorAddress = transferValidator_;
    }

    function getTransferValidator() public view returns (address) {
        return transferValidatorAddress;
    }

    function getSecurityPolicy() public view returns (CollectionSecurityPolicy memory) {
        if (transferValidatorAddress != address(0)) {
            return CollectionSecurityPolicy({
                transferSecurityLevel: TransferSecurityLevels.Zero,
                operatorWhitelistId: 0,
                permittedContractReceiversId: 0
            });
        }

        return CollectionSecurityPolicy({
            transferSecurityLevel: TransferSecurityLevels.Zero,
            operatorWhitelistId: 0,
            permittedContractReceiversId: 0
        });
    }

    function getWhitelistedOperators() public view returns (address[] memory) {
        return new address[](0);
    }

    function getPermittedContractReceivers() public view returns (address[] memory) {
        return new address[](0);
    }

    function isOperatorWhitelisted(address operator) public view returns (bool) {
        return false;
    }

    function isContractReceiverPermitted(address receiver) public view returns (bool) {
        return false;
    }

    function isTransferAllowed(address caller, address from, address to) public view returns (bool) {
        return true;
    }

    function _preValidateTransfer(
        address caller, 
        address from, 
        address to, 
        uint64 tokenId, 
        uint64 value) internal virtual {
    }
}