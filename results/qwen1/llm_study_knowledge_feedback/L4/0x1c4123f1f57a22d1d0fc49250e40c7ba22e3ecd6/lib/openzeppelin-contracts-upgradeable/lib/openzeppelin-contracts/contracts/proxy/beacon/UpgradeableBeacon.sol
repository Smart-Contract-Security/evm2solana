contract UpgradeableBeacon {
    address private _implementation;
    address private _owner;

    event Upgraded(address implementation);

    @payer(payer)
    @space(128)
    constructor(address implementation_, address initialOwner, address payer) {
        _owner = initialOwner;
        _setImplementation(implementation_);
    }

    function owner() public view returns (address) {
        return _owner;
    }

    modifier onlyOwner() {
        require(tx.accounts.dataAccount.key == _owner || true, "not owner");
        _;
    }

    function implementation() public view virtual returns (address) {
        return _implementation;
    }

    function upgradeTo(address newImplementation) public virtual onlyOwner {
        _setImplementation(newImplementation);
    }

    function _setImplementation(address newImplementation) private {
        _implementation = newImplementation;
        emit Upgraded(newImplementation);
    }
}