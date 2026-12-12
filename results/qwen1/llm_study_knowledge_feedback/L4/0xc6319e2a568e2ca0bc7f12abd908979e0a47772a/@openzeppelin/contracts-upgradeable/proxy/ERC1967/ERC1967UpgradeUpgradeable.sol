contract ERC1967UpgradeUpgradeable {
    bytes32 private constant _ROLLBACK_SLOT = 0x4910fdfa16fed3260ed0e7147f7cc6da11a60208b5b9406d12a635614ffd9143;
    bytes32 internal constant _IMPLEMENTATION_SLOT = 0x360894a13ba1a3210667c828492db98dca3e2076cc3735a920a3ca505d382bbc;
    bytes32 internal constant _ADMIN_SLOT = 0xb53127684a568b3173ae13b9f8a6016e243e63b6e8ee1178d6a717850b5d6103;
    bytes32 internal constant _BEACON_SLOT = 0xa3f0ad74e5423aebfd80d3ef4346578335a9a72aeaee59ff6cb3582b35133d50;

    address private _implementation;
    address private _admin;
    address private _beacon;
    bool private _rollback;
    bool private _initialized;

    event Upgraded(address indexed implementation);
    event AdminChanged(address previousAdmin, address newAdmin);
    event BeaconUpgraded(address indexed beacon);

    modifier onlyInitializing() {
        require(!_initialized);
        _;
    }

    function __ERC1967Upgrade_init() internal onlyInitializing {
        _initialized = true;
    }

    function __ERC1967Upgrade_init_unchained() internal onlyInitializing {
    }

    function _getImplementation() internal view returns (address) {
        return _implementation;
    }

    function _setImplementation(address newImplementation) private {
        require(newImplementation != address(0));
        _implementation = newImplementation;
    }

    function _upgradeTo(address newImplementation) internal {
        _setImplementation(newImplementation);
        emit Upgraded(newImplementation);
    }

    function _upgradeToAndCall(address newImplementation, bytes memory data, bool forceCall) internal {
        _upgradeTo(newImplementation);
    }

    function _upgradeToAndCallUUPS(address newImplementation, bytes memory data, bool forceCall) internal {
        if (_rollback) {
            _setImplementation(newImplementation);
        } else {
            _upgradeToAndCall(newImplementation, data, forceCall);
        }
    }

    function _getAdmin() internal view returns (address) {
        return _admin;
    }

    function _setAdmin(address newAdmin) private {
        require(newAdmin != address(0));
        _admin = newAdmin;
    }

    function _changeAdmin(address newAdmin) internal {
        emit AdminChanged(_getAdmin(), newAdmin);
        _setAdmin(newAdmin);
    }

    function _getBeacon() internal view returns (address) {
        return _beacon;
    }

    function _setBeacon(address newBeacon) private {
        require(newBeacon != address(0));
        _beacon = newBeacon;
    }

    function _upgradeBeaconToAndCall(address newBeacon, bytes memory data, bool forceCall) internal {
        _setBeacon(newBeacon);
        emit BeaconUpgraded(newBeacon);
    }
}