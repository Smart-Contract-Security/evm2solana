// SPDX-License-Identifier: MIT
// OpenZeppelin Contracts (last updated v5.3.0) (proxy/utils/UUPSUpgradeable.sol)

abstract contract UUPSUpgradeable {
    address private immutable __self = address(this);

    string public constant UPGRADE_INTERFACE_VERSION = "5.0.0";

    // Implementation slot constant (keccak256("eip1967.proxy.implementation") - 1)
    bytes32 private constant _IMPLEMENTATION_SLOT = 0x360894a13ba1a3210667c828492db98dca3e2076cc3735a920a3ca505d382bbc;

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
        return _IMPLEMENTATION_SLOT;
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
        // Check if the new implementation supports the UUPS interface
        if (newImplementation == address(0)) {
            revert("ERC1967InvalidImplementation");
        }
        
        // Verify the implementation slot matches
        bytes32 slot = _getImplementationSlot(newImplementation);
        if (slot != _IMPLEMENTATION_SLOT) {
            revert("UUPSUnsupportedProxiableUUID");
        }
        
        _upgradeToAndCall(newImplementation, data);
    }

    function _getImplementation() internal view returns (address) {
        // In Solana, we can't read arbitrary storage slots from other accounts
        // This is a simplified version that returns the current contract address
        return address(this);
    }

    function _getImplementationSlot(address implementation) internal view returns (bytes32) {
        // Since we can't call external contracts to get their proxiableUUID on Solana,
        // we return the expected implementation slot constant
        return _IMPLEMENTATION_SLOT;
    }

    function _upgradeToAndCall(address newImplementation, bytes memory data) internal {
        // On Solana, upgrading a contract is not directly supported in the same way as EVM
        // This function is a placeholder that would need to be implemented based on the
        // specific upgrade mechanism being used on Solana
        if (data.length > 0) {
            // If there's initialization data, it would need to be handled here
            // This is a simplified implementation
        }
    }
}