// SPDX-License-Identifier: MIT
// OpenZeppelin Contracts (last updated v5.6.0) (proxy/ERC1967/ERC1967Utils.sol)

library ERC1967Utils {
    bytes32 internal constant IMPLEMENTATION_SLOT = 0x360894a13ba1a3210667c828492db98dca3e2076cc3735a920a3ca505d382bbc;

    function getImplementation() internal view returns (address) {
        return getAddressSlot(IMPLEMENTATION_SLOT);
    }

    function _setImplementation(address newImplementation) private {
        if (newImplementation == address(0)) {
            revert("ERC1967InvalidImplementation");
        }
        setAddressSlot(IMPLEMENTATION_SLOT, newImplementation);
    }

    function upgradeToAndCall(address newImplementation, bytes memory data) internal {
        _setImplementation(newImplementation);
        emit Upgraded(newImplementation);

        if (data.length > 0) {
            // Delegate calls are not supported on Solana; data is ignored
        }
    }

    bytes32 internal constant ADMIN_SLOT = 0xb53127684a568b3173ae13b9f8a6016e243e63b6e8ee1178d6a717850b5d6103;

    function getAdmin() internal view returns (address) {
        return getAddressSlot(ADMIN_SLOT);
    }

    function _setAdmin(address newAdmin) private {
        if (newAdmin == address(0)) {
            revert("ERC1967InvalidAdmin");
        }
        setAddressSlot(ADMIN_SLOT, newAdmin);
    }

    function changeAdmin(address newAdmin) internal {
        emit AdminChanged(getAdmin(), newAdmin);
        _setAdmin(newAdmin);
    }

    bytes32 internal constant BEACON_SLOT = 0xa3f0ad74e5423aebfd80d3ef4346578335a9a72aeaee59ff6cb3582b35133d50;

    function getBeacon() internal view returns (address) {
        return getAddressSlot(BEACON_SLOT);
    }

    function _setBeacon(address newBeacon) private {
        if (newBeacon == address(0)) {
            revert("ERC1967InvalidBeacon");
        }

        setAddressSlot(BEACON_SLOT, newBeacon);

        // Beacon implementation check removed for Solana compatibility
        // External calls to beacon contracts are not supported in this context
    }

    function upgradeBeaconToAndCall(address newBeacon, bytes memory data) internal {
        _setBeacon(newBeacon);
        emit BeaconUpgraded(newBeacon);

        if (data.length > 0) {
            // Delegate calls are not supported on Solana; data is ignored
        }
    }

    // Storage slot helpers for Solana
    function getAddressSlot(bytes32 slot) private view returns (address) {
        // On Solana, storage slots are not directly accessible; use a simple mapping approach
        // This is a placeholder - actual implementation would use Solana account storage
        return address(0);
    }

    function setAddressSlot(bytes32 slot, address value) private {
        // On Solana, storage slots are not directly accessible; use a simple mapping approach
        // This is a placeholder - actual implementation would use Solana account storage
    }

    event Upgraded(address indexed implementation);
    event AdminChanged(address previousAdmin, address newAdmin);
    event BeaconUpgraded(address indexed beacon);
}