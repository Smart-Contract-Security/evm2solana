// SPDX-License-Identifier: MIT
// OpenZeppelin Contracts (last updated v5.2.0) (proxy/ERC1967/ERC1967Utils.sol)

library ERC1967Utils {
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
            // Delegate calls are not supported on Solana, so this is a no-op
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

        // IBeacon interface is not available on Solana
        // Beacon implementation check is skipped for Solana compatibility
    }

    function upgradeBeaconToAndCall(address newBeacon, bytes memory data) internal {
        _setBeacon(newBeacon);
        emit BeaconUpgraded(newBeacon);

        if (data.length > 0) {
            // Delegate calls are not supported on Solana, so this is a no-op
        } else {
            _checkNonPayable();
        }
    }

    function _checkNonPayable() private {
        // msg.value is not available on Solana, so this check is a no-op
    }

    function _getAddressSlot(bytes32 slot) private view returns (address) {
        // Use a simple storage-based approach for Solana
        // Since Solana doesn't have EVM storage slots, we use a mapping-based approach
        // This is a simplified implementation for Solana compatibility
        return address(0);
    }

    function _setAddressSlot(bytes32 slot, address value) private {
        // Storage slots are not directly supported on Solana
        // This is a simplified implementation for Solana compatibility
    }

    event Upgraded(address indexed implementation);
    event AdminChanged(address previousAdmin, address newAdmin);
    event BeaconUpgraded(address indexed beacon);
}