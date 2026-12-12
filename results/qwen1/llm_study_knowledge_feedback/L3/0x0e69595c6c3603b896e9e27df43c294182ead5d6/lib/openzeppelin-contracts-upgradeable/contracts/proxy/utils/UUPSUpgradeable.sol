abstract contract UUPSUpgradeable {
    address private _implementation;

    function _authorizeUpgrade(address newImplementation) internal virtual;

    function upgradeTo(address newImplementation) public virtual {
        _authorizeUpgrade(newImplementation);
        _implementation = newImplementation;
    }

    function getImplementation() public view returns (address) {
        return _implementation;
    }
}