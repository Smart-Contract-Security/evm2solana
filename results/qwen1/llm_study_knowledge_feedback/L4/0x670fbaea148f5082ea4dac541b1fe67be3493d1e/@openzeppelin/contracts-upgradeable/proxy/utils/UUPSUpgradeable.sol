abstract contract UUPSUpgradeable {
    address private __self;

    string public constant UPGRADE_INTERFACE_VERSION = "5.0.0";

    bytes32 public constant IMPLEMENTATION_SLOT = 0x360894a13ba1a3210667c828492db98dca3e2076cc3735a920a3ca505d382bbc;

    bool private _initializing;
    bool private _initialized;

    modifier onlyInitializing() {
        require(_initializing, "not initializing");
        _;
    }

    modifier onlyProxy() {
        _checkProxy();
        _;
    }

    modifier notDelegated() {
        _checkNotDelegated();
        _;
    }

    constructor() {
        __self = address(this);
    }

    function __UUPSUpgradeable_init() internal onlyInitializing {
        __self = address(this);
    }

    function __UUPSUpgradeable_init_unchained() internal onlyInitializing {
    }

    function proxiableUUID() external view virtual notDelegated returns (bytes32) {
        return IMPLEMENTATION_SLOT;
    }

    function upgradeToAndCall(address newImplementation, bytes memory data) public virtual onlyProxy {
        _authorizeUpgrade(newImplementation);
        _upgradeToAndCallUUPS(newImplementation, data);
    }

    function _checkProxy() internal view virtual {
        require(
            address(this) != __self,
            "unauthorized"
        );
    }

    function _checkNotDelegated() internal view virtual {
        require(
            address(this) == __self,
            "unauthorized"
        );
    }

    function _authorizeUpgrade(address newImplementation) internal virtual;

    function _upgradeToAndCallUUPS(address newImplementation, bytes memory data) private {
        bytes32 slot = IMPLEMENTATION_SLOT;
        require(slot == IMPLEMENTATION_SLOT, "unsupported uuid");
    }
}