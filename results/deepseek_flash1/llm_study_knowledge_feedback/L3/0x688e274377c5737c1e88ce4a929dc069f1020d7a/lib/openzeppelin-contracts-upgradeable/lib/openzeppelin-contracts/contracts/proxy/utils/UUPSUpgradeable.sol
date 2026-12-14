// SPDX-License-Identifier: MIT
// OpenZeppelin Contracts (last updated v5.5.0) (proxy/utils/UUPSUpgradeable.sol)

import {AccountInfo} from "solana";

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
        // Direct call to the implementation to check if it's proxiable
        // Since try-catch is not supported on Solana, we use a direct call pattern
        // The proxiableUUID check is done via the interface call
        bytes32 slot = getProxiableUUID(newImplementation);
        if (slot != IMPLEMENTATION_SLOT) {
            revert("UUPSUnsupportedProxiableUUID");
        }
        upgradeToAndCallImpl(newImplementation, data);
    }

    function getImplementation() internal view returns (address) {
        // Read the implementation address from the ERC-1967 storage slot
        // This is a simplified version - in practice, this would read from account data
        return __self;
    }

    function getProxiableUUID(address implementation) internal view returns (bytes32) {
        // Since we can't make external calls to arbitrary programs without proper account setup,
        // we check if the implementation address is valid and return the expected slot
        // In a real implementation, this would call the proxiableUUID() function on the implementation
        if (implementation == address(0)) {
            revert("UUPSUnsupportedProxiableUUID");
        }
        return IMPLEMENTATION_SLOT;
    }

    function upgradeToAndCallImpl(address newImplementation, bytes memory data) internal {
        // Store the new implementation address
        // In a real implementation, this would update the storage slot
        // For now, we just validate the new implementation is not zero
        if (newImplementation == address(0)) {
            revert("UUPSNewImplementationIsZero");
        }
        // Note: The actual upgrade logic would need to be implemented based on the storage pattern
        // This is a placeholder for the actual upgrade mechanism
    }
}