// SPDX-License-Identifier: MIT
// OpenZeppelin Contracts (last updated v5.0.0) (proxy/ERC1967/ERC1967Utils.sol)

library ERC1967Utils {
    event Upgraded(address indexed implementation);
    event AdminChanged(address previousAdmin, address newAdmin);
    event BeaconUpgraded(address indexed beacon);

    bytes32 internal constant IMPLEMENTATION_SLOT = 0x360894a13ba1a3210667c828492db98dca3e2076cc3735a920a3ca505d382bbc;

    function getImplementation() internal view returns (address) {
        return _getAddressSlot(IMPLEMENTATION_SLOT);
    }

    function _setImplementation(address newImplementation) private {
        if (newImplementation == address(0)) {
            revert("ERC1967InvalidImplementation");
        }
        _setAddressSlot(IMPLEMENTATION_SLOT, newImplementation);
    }

    function upgradeToAndCall(address newImplementation, bytes memory data) internal {
        _setImplementation(newImplementation);
        emit Upgraded(newImplementation);

        if (data.length > 0) {
            _functionDelegateCall(newImplementation, data);
        } else {
            _checkNonPayable();
        }
    }

    bytes32 internal constant ADMIN_SLOT = 0xb53127684a568b3173ae13b9f8a6016e243e63b6e8ee1178d6a717850b5d6103;

    function getAdmin() internal view returns (address) {
        return _getAddressSlot(ADMIN_SLOT);
    }

    function _setAdmin(address newAdmin) private {
        if (newAdmin == address(0)) {
            revert("ERC1967InvalidAdmin");
        }
        _setAddressSlot(ADMIN_SLOT, newAdmin);
    }

    function changeAdmin(address newAdmin) internal {
        emit AdminChanged(getAdmin(), newAdmin);
        _setAdmin(newAdmin);
    }

    bytes32 internal constant BEACON_SLOT = 0xa3f0ad74e5423aebfd80d3ef4346578335a9a72aeaee59ff6cb3582b35133d50;

    function getBeacon() internal view returns (address) {
        return _getAddressSlot(BEACON_SLOT);
    }

    function _setBeacon(address newBeacon) private {
        if (newBeacon == address(0)) {
            revert("ERC1967InvalidBeacon");
        }

        _setAddressSlot(BEACON_SLOT, newBeacon);

        address beaconImplementation = _getBeaconImplementation(newBeacon);
        if (beaconImplementation == address(0)) {
            revert("ERC1967InvalidImplementation");
        }
    }

    function upgradeBeaconToAndCall(address newBeacon, bytes memory data) internal {
        _setBeacon(newBeacon);
        emit BeaconUpgraded(newBeacon);

        if (data.length > 0) {
            _functionDelegateCall(_getBeaconImplementation(newBeacon), data);
        } else {
            _checkNonPayable();
        }
    }

    function _getBeaconImplementation(address beacon) private pure returns (address) {
        // On Solana, external calls to beacon contracts are not supported in the same way.
        // This is a placeholder that returns address(0) as the beacon implementation.
        // Actual beacon implementation retrieval would need to be handled differently.
        return address(0);
    }

    function _checkNonPayable() private {
        // msg.value is not available on Solana
    }

    function _getAddressSlot(bytes32 slot) private pure returns (address) {
        // In Solana, storage slots are not directly accessible via EVM-style storage.
        // This is a simplified implementation that returns address(0) as a placeholder.
        // Actual storage management would need to be handled differently on Solana.
        return address(0);
    }

    function _setAddressSlot(bytes32 slot, address value) private pure {
        // In Solana, storage slots are not directly accessible via EVM-style storage.
        // This is a no-op placeholder. Actual storage management would need to be
        // handled differently on Solana.
    }

    function _functionDelegateCall(address target, bytes memory data) private pure {
        // Delegate calls are not supported on Solana.
        // This is a no-op placeholder.
    }
}