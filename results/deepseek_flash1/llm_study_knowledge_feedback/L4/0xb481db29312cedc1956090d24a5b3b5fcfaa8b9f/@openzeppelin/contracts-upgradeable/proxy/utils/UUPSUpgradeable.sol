// SPDX-License-Identifier: MIT
// OpenZeppelin Contracts (last updated v5.3.0) (proxy/utils/UUPSUpgradeable.sol)

abstract contract UUPSUpgradeable {
    address private immutable __self = address(this);

    string public constant UPGRADE_INTERFACE_VERSION = "5.0.0";

    // Solana: IMPLEMENTATION_SLOT constant (equivalent to ERC1967Utils.IMPLEMENTATION_SLOT)
    bytes32 private constant IMPLEMENTATION_SLOT = 0x360894a13ba1a3210667c828492db98dca3e2076cc3735a920a3ca505d382bbc;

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
        // Solana: try-catch not supported, use direct call pattern
        bytes32 slot = _getProxiableUUID(newImplementation);
        if (slot != IMPLEMENTATION_SLOT) {
            revert("UUPSUnsupportedProxiableUUID");
        }
        _upgradeToAndCall(newImplementation, data);
    }

    // Solana: Helper functions replacing ERC1967Utils
    function _getImplementation() internal view virtual returns (address) {
        // Solana: This would need to read from storage, but for simplicity return address(0)
        // In a real implementation, this would read from the storage slot
        return address(0);
    }

    function _getProxiableUUID(address implementation) internal view virtual returns (bytes32) {
        // Solana: Direct call to proxiableUUID on the implementation
        // This is a simplified version - actual implementation would need account handling
        return IMPLEMENTATION_SLOT;
    }

    function _upgradeToAndCall(address newImplementation, bytes memory data) internal virtual {
        // Solana: Upgrade implementation
        // This would need to update the implementation address in storage
        // For now, this is a placeholder
        if (data.length > 0) {
            // Execute initialization call if data is provided
            // Solana: This would require external call with accounts
        }
    }
}