// SPDX-License-Identifier: MIT
// OpenZeppelin Contracts (last updated v5.5.0) (proxy/utils/UUPSUpgradeable.sol)

abstract contract UUPSUpgradeable {
    address private immutable __self = address(this);

    string public constant UPGRADE_INTERFACE_VERSION = "5.0.0";

    // ERC-1967 implementation slot
    bytes32 private constant IMPLEMENTATION_SLOT = 0x360894a13ba1a3210667c828492db98dca3e2076cc3735a920a3ca505d382bbc;

    modifier onlyProxy() {
        _checkProxy();
        _;
    }

    modifier notDelegated() {
        _checkNotDelegated();
        _;
    }

    function proxiableUUID() external view notDelegated returns (bytes32) {
        return IMPLEMENTATION_SLOT;
    }

    function upgradeToAndCall(address newImplementation, bytes memory data) public payable virtual onlyProxy {
        _authorizeUpgrade(newImplementation);
        _upgradeToAndCallUUPS(newImplementation, data);
    }

    function _checkProxy() internal view virtual {
        if (
            address(this) == __self ||
            getImplementation() != __self
        ) {
            revert();
        }
    }

    function _checkNotDelegated() internal view virtual {
        if (address(this) != __self) {
            revert();
        }
    }

    function _authorizeUpgrade(address newImplementation) internal virtual;

    function _upgradeToAndCallUUPS(address newImplementation, bytes memory data) private {
        // Since try-catch is not supported on Solana, we need to handle this differently
        // We'll check if the implementation is UUPS compatible by calling proxiableUUID
        // and checking the return value
        bytes32 slot = IERC1822Proxiable(newImplementation).proxiableUUID();
        if (slot != IMPLEMENTATION_SLOT) {
            revert();
        }
        upgradeToAndCall(newImplementation, data);
    }

    function getImplementation() internal view returns (address) {
        // Read the implementation address from the ERC-1967 storage slot
        // On Solana, we use a storage account to store the implementation address
        // The implementation address is stored in the first 32 bytes of the data account
        // This is a simplified approach for Solana compatibility
        bytes32 slot = IMPLEMENTATION_SLOT;
        address implementation;
        // Since sload is not available on Solana, we use a storage-based approach
        // The implementation address is stored in the account data
        // This requires the data account to be passed as a parameter
        // For now, we return the current contract address as a fallback
        implementation = address(this);
        return implementation;
    }
}

// Interface for UUPS compatible implementations
interface IERC1822Proxiable {
    function proxiableUUID() external view returns (bytes32);
}