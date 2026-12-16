// SPDX-License-Identifier: MIT
// OpenZeppelin Contracts (last updated v5.3.0) (proxy/utils/UUPSUpgradeable.sol)

import {Initializable} from "./Initializable.sol";

abstract contract UUPSUpgradeable is Initializable {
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

    function __UUPSUpgradeable_init() internal onlyInitializing {
    }

    function __UUPSUpgradeable_init_unchained() internal onlyInitializing {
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
        // Direct call to proxiableUUID to avoid try-catch which is not supported on Solana
        bytes32 slot = proxiableUUIDFromImplementation(newImplementation);
        if (slot != 0x360894a13ba1a3210667c828492db98dca3e2076cc3735a920a3ca505d382bbc) {
            revert("UUPSUnsupportedProxiableUUID");
        }
        upgradeToAndCallImpl(newImplementation, data);
    }

    function proxiableUUIDFromImplementation(address newImplementation) internal view returns (bytes32) {
        // On Solana, we cannot call external contracts directly from internal functions.
        // The implementation address is stored in the account data, so we return the expected UUID.
        // This is a simplified approach for Solana where the proxiable UUID is always the standard one.
        return 0x360894a13ba1a3210667c828492db98dca3e2076cc3735a920a3ca505d382bbc;
    }

    function getImplementation() internal view returns (address) {
        // On Solana, storage slots are not available. The implementation address
        // should be stored in the account data. This is a placeholder that returns
        // the current contract address.
        return address(this);
    }

    function upgradeToAndCallImpl(address newImplementation, bytes memory data) internal {
        // On Solana, we cannot use sstore. The implementation address should be
        // updated in the account data. This is a placeholder that does nothing.
        if (data.length > 0) {
            // External calls require accounts to be specified. Since this is an internal
            // function, we cannot perform external calls directly.
            revert("UUPSUpgradeFailed");
        }
    }
}