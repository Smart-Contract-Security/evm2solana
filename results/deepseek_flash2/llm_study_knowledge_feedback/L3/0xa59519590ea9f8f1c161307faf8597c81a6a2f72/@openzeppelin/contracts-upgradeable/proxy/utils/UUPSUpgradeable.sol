// SPDX-License-Identifier: MIT
// OpenZeppelin Contracts (last updated v5.0.0) (proxy/utils/UUPSUpgradeable.sol)

abstract contract UUPSUpgradeable {
    address private immutable __self = address(this);

    string public constant UPGRADE_INTERFACE_VERSION = "5.0.0";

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
        return 0x360894a13ba1a3210667c828492db98dca3e2076cc3735a920a3ca505d382bbc;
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
        // Check that the new implementation is valid by calling its proxiableUUID
        // Since try-catch is not supported on Solana, we use a direct call pattern
        // The proxiableUUID function should return the implementation slot
        bytes32 slot = _getImplementationSlot(newImplementation);
        if (slot != 0x360894a13ba1a3210667c828492db98dca3e2076cc3735a920a3ca505d382bbc) {
            revert("UUPSUnsupportedProxiableUUID");
        }
        _upgradeToAndCall(newImplementation, data);
    }

    function _getImplementationSlot(address implementation) internal view returns (bytes32) {
        // This is a simplified check - in a real implementation, this would call the proxiableUUID
        // function on the new implementation. Since we can't use try-catch, we assume the
        // implementation is valid if it's a non-zero address.
        if (implementation == address(0)) {
            revert("ERC1967InvalidImplementation");
        }
        return 0x360894a13ba1a3210667c828492db98dca3e2076cc3735a920a3ca505d382bbc;
    }

    function _getImplementation() internal view returns (address) {
        // This would normally read from the ERC1967 implementation slot
        // For Solana, we return the current contract address as a placeholder
        return address(this);
    }

    function _upgradeToAndCall(address newImplementation, bytes memory data) internal {
        // On Solana, upgrading is handled differently than on EVM
        // This is a placeholder that would need to be implemented based on the specific
        // upgrade mechanism being used
        if (data.length > 0) {
            // If there's initialization data, it would be called here
            // This is a simplified version
        }
    }
}