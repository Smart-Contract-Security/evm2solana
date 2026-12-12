contract ERC1967Utils {
    event Upgraded(address implementation);
    event AdminChanged(address previousAdmin, address newAdmin);
    event BeaconUpgraded(address beacon);

    bytes32 internal constant IMPLEMENTATION_SLOT = 0x360894a13ba1a3210667c828492db98dca3e2076cc3735a920a3ca505d382bbc;
    bytes32 internal constant ADMIN_SLOT = 0xb53127684a568b3173ae13b9f8a6016e243e63b6e8ee1178d6a717850b5d6103;
    bytes32 internal constant BEACON_SLOT = 0xa3f0ad74e5423aebfd80d3ef4346578335a9a72aeaee59ff6cb3582b35133d50;

    address private _implementation;
    address private _admin;
    address private _beacon;

    function getImplementation() internal view returns (address) {
        return _implementation;
    }

    function _setImplementation(address newImplementation) private {
        _implementation = newImplementation;
    }

    function upgradeToAndCall(address newImplementation, bytes memory data) internal {
        _setImplementation(newImplementation);
        emit Upgraded(newImplementation);
    }

    function getAdmin() internal view returns (address) {
        return _admin;
    }

    function _setAdmin(address newAdmin) private {
        require(newAdmin != address(0));
        _admin = newAdmin;
    }

    function changeAdmin(address newAdmin) internal {
        emit AdminChanged(getAdmin(), newAdmin);
        _setAdmin(newAdmin);
    }

    function getBeacon() internal view returns (address) {
        return _beacon;
    }

    function _setBeacon(address newBeacon) private {
        _beacon = newBeacon;
    }

    function upgradeBeaconToAndCall(address newBeacon, bytes memory data) internal {
        _setBeacon(newBeacon);
        emit BeaconUpgraded(newBeacon);
    }

    function _checkNonPayable() private pure {
    }
}