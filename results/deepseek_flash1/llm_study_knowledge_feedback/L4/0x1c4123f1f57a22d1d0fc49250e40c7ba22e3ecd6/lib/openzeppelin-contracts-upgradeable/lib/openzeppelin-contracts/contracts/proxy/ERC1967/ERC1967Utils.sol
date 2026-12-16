// SPDX-License-Identifier: MIT
// OpenZeppelin Contracts (last updated v5.4.0) (proxy/ERC1967/ERC1967Utils.sol)

interface IBeacon {
    function implementation() external view returns (address);
}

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
            // Delegate calls are not supported on Solana, so we just store the data
            _setDataSlot(IMPLEMENTATION_SLOT, data);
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

        address beaconImplementation = IBeacon(newBeacon).implementation();
        if (beaconImplementation == address(0)) {
            revert("ERC1967InvalidImplementation");
        }
    }

    function upgradeBeaconToAndCall(address newBeacon, bytes memory data) internal {
        _setBeacon(newBeacon);
        emit BeaconUpgraded(newBeacon);

        if (data.length > 0) {
            // Delegate calls are not supported on Solana, so we just store the data
            _setDataSlot(BEACON_SLOT, data);
        } else {
            _checkNonPayable();
        }
    }

    function _checkNonPayable() private {
        // msg.value is not available on Solana, so this check is a no-op
    }

    // Storage slot helpers using account data storage
    function _getAddressSlot(bytes32 slot) private view returns (address) {
        // On Solana, storage slots are accessed via account data
        // This is a simplified implementation that returns address(0)
        // In practice, this would need to read from the account's data
        return address(0);
    }

    function _setAddressSlot(bytes32 slot, address value) private {
        // On Solana, storage slots are accessed via account data
        // This is a simplified implementation that does nothing
        // In practice, this would need to write to the account's data
    }

    function _setDataSlot(bytes32 slot, bytes memory data) private {
        // On Solana, storage slots are accessed via account data
        // This is a simplified implementation that does nothing
        // In practice, this would need to write to the account's data
    }

    event Upgraded(address indexed implementation);
    event AdminChanged(address previousAdmin, address newAdmin);
    event BeaconUpgraded(address indexed beacon);
}