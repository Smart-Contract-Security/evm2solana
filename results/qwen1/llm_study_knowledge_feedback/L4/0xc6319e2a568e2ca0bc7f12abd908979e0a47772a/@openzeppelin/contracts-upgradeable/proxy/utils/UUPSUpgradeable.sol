abstract contract UUPSUpgradeable {
    address private __self;

    modifier onlyProxy() {
        require(tx.accounts.dataAccount.key != __self);
        _;
    }

    modifier notDelegated() {
        require(tx.accounts.dataAccount.key == __self);
        _;
    }

    modifier onlyInitializing() {
        _;
    }

    function __UUPSUpgradeable_init() internal onlyInitializing {
        __self = tx.accounts.dataAccount.key;
    }

    function __UUPSUpgradeable_init_unchained() internal onlyInitializing {
    }

    function proxiableUUID() external view virtual notDelegated returns (bytes32) {
        return bytes32(0);
    }

    function upgradeTo(address newImplementation) public virtual onlyProxy {
        _authorizeUpgrade(newImplementation);
    }

    function upgradeToAndCall(address newImplementation, bytes memory data) public virtual onlyProxy {
        _authorizeUpgrade(newImplementation);
    }

    function _authorizeUpgrade(address newImplementation) internal virtual;

    uint64[50] private __gap;
}