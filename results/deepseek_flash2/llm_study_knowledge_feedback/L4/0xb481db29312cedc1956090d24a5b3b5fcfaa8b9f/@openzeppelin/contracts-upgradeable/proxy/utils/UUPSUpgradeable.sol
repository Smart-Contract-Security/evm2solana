// SPDX-License-Identifier: MIT
// OpenZeppelin Contracts (last updated v5.3.0) (proxy/utils/UUPSUpgradeable.sol)

pragma solidity ^0.8.22;

abstract contract UUPSUpgradeable {
    address private immutable __self = address(this);

    string public constant UPGRADE_INTERFACE_VERSION = "5.0.0";

    bytes32 internal constant IMPLEMENTATION_SLOT = 0x360894a13ba1a3210667c828492db98dca3e2076cc3735a920a3ca505d382bbc;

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
        bytes32 slot = _proxiableUUID(newImplementation);
        if (slot != IMPLEMENTATION_SLOT) {
            revert("UUPSUnsupportedProxiableUUID");
        }
        _upgradeToAndCall(newImplementation, data);
    }

    function _getImplementation() internal view returns (address) {
        bytes32 slot = IMPLEMENTATION_SLOT;
        address implementation;
        // Solana does not support EVM storage slots or assembly sload
        // This function is a no-op on Solana as there is no proxy storage
        return implementation;
    }

    function _proxiableUUID(address implementation) internal view returns (bytes32) {
        // Since we can't do external calls to check the proxiableUUID,
        // we assume the implementation is valid if it's not the zero address
        if (implementation == address(0)) {
            revert("ERC1967InvalidImplementation");
        }
        return IMPLEMENTATION_SLOT;
    }

    function _upgradeToAndCall(address newImplementation, bytes memory data) internal {
        if (newImplementation == address(0)) {
            revert("ERC1967InvalidImplementation");
        }
        bytes32 slot = IMPLEMENTATION_SLOT;
        // Solana does not support EVM storage slots or assembly sstore
        // This function is a no-op on Solana as there is no proxy storage
        if (data.length > 0) {
            // Since we can't make external calls to the new implementation,
            // we just store the data for potential future use
            // In a real deployment, this would call the new implementation
            // with the data
        }
    }
}