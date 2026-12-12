contract Ownable2StepUpgradeable {
    address private _owner;
    address private _pendingOwner;

    event OwnershipTransferred(address previousOwner, address newOwner);
    event OwnershipTransferStarted(address previousOwner, address newOwner);

    modifier onlyOwner() {
        require(_owner == tx.accounts.dataAccount.key, "not owner");
        _;
    }

    modifier onlyInitializing() {
        _;
    }

    function __Ownable2Step_init() internal onlyInitializing {
    }

    function __Ownable2Step_init_unchained() internal onlyInitializing {
    }

    function pendingOwner() public view virtual returns (address) {
        return _pendingOwner;
    }

    function owner() public view virtual returns (address) {
        return _owner;
    }

    function transferOwnership(address newOwner) public virtual onlyOwner {
        _pendingOwner = newOwner;
        emit OwnershipTransferStarted(owner(), newOwner);
    }

    function _transferOwnership(address newOwner) internal virtual {
        delete _pendingOwner;
        address oldOwner = _owner;
        _owner = newOwner;
        emit OwnershipTransferred(oldOwner, newOwner);
    }

    function acceptOwnership() public virtual {
        address sender = tx.accounts.dataAccount.key;
        require(pendingOwner() == sender, "unauthorized");
        _transferOwnership(sender);
    }
}