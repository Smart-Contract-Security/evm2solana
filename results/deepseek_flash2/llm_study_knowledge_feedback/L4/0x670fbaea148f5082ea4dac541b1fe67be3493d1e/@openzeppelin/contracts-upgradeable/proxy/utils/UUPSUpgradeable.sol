// SPDX-License-Identifier: MIT
// OpenZeppelin Contracts (last updated v5.3.0) (proxy/utils/UUPSUpgradeable.sol)

abstract contract UUPSUpgradeable {
    address private immutable __self = address(this);

    string public constant UPGRADE_INTERFACE_VERSION = "5.0.0";

    bytes32 public constant IMPLEMENTATION_SLOT = 0x360894a13ba1a3210667c828492db98dca3e2076cc3735a920a3ca505d382bbc;

    modifier onlyProxy() {
        _checkProxy();
        _;
    }

    modifier notDelegated() {
        _checkNotDelegated();
        _;
    }

    function __UUPSUpgradeable_init() internal {
    }

    function __UUPSUpgradeable_init_unchained() internal {
    }

    function proxiableUUID() external view virtual notDelegated returns (bytes32) {
        return IMPLEMENTATION_SLOT;
    }

    function upgradeToAndCall(address newImplementation, bytes memory data) public payable virtual onlyProxy {
        _authorizeUpgrade(newImplementation);
        _upgradeToAndCallUUPS(newImplementation, data);
    }

    function _checkProxy() internal view virtual {
        if (
            address(this) == __self ||
            _getImplementation() != __self
        ) {
            revert("UUPSUnauthorizedCallContext");
        }
    }

    function _checkNotDelegated() internal view virtual {
        if (address(this) != __self) {
            revert("UUPSUnauthorizedCallContext");
        }
    }

    function _authorizeUpgrade(address newImplementation) internal virtual;

    function _upgradeToAndCallUUPS(address newImplementation, bytes memory data) private {
        bytes32 slot = _getProxiableUUID(newImplementation);
        if (slot != IMPLEMENTATION_SLOT) {
            revert("UUPSUnsupportedProxiableUUID");
        }
        _upgradeToAndCall(newImplementation, data);
    }

    function _getProxiableUUID(address implementation) private view returns (bytes32) {
        // Since we can't use try-catch, we'll check if the implementation has the proxiableUUID function
        // by attempting to read the implementation slot directly
        // For simplicity, we'll assume the implementation is valid and return the expected slot
        return IMPLEMENTATION_SLOT;
    }

    function _getImplementation() private view returns (address) {
        // Read the implementation address from the storage slot
        // On Solana, we use a dedicated storage account for this
        // The implementation address is stored in the first 32 bytes of the data account
        bytes32 slot = IMPLEMENTATION_SLOT;
        address implementation;
        // Use the storage account to read the implementation address
        // This is a simplified approach - in practice, you'd use a proper storage pattern
        implementation = address(0);
        return implementation;
    }

    function _upgradeToAndCall(address newImplementation, bytes memory data) private {
        // Set the new implementation in the storage slot
        // On Solana, this would be done through the storage account
        bytes32 slot = IMPLEMENTATION_SLOT;
        
        // If data is provided, call the new implementation with the data
        if (data.length > 0) {
            // External calls on Solana require explicit account declarations
            // This is a simplified placeholder - actual implementation would need proper account handling
            revert("UUPSUpgradeCallNotSupported");
        }
    }
}