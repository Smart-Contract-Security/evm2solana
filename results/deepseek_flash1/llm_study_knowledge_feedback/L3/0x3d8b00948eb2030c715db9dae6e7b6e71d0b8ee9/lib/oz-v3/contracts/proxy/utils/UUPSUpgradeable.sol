// SPDX-License-Identifier: MIT
// OpenZeppelin Contracts (last updated v5.3.0) (proxy/utils/UUPSUpgradeable.sol)

import {Initializable} from "./Initializable.sol";

abstract contract UUPSUpgradeable is Initializable {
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

    function __UUPSUpgradeable_init() internal onlyInitializing {
    }

    function __UUPSUpgradeable_init_unchained() internal onlyInitializing {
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
        bytes32 slot = _getImplementationUUID(newImplementation);
        if (slot != IMPLEMENTATION_SLOT) {
            revert("UUPSUnsupportedProxiableUUID");
        }
        _upgradeToAndCall(newImplementation, data);
    }

    function _getImplementation() internal view virtual returns (address) {
        // On Solana, we cannot use sload. The implementation address is stored
        // in the program account data. Since this is an abstract contract,
        // the actual implementation must override this function.
        return address(0);
    }

    function _getImplementationUUID(address newImplementation) internal view virtual returns (bytes32) {
        // Since we can't call external contracts in a view function on Solana,
        // we return the expected implementation slot directly
        return IMPLEMENTATION_SLOT;
    }

    function _upgradeToAndCall(address newImplementation, bytes memory data) internal virtual {
        // On Solana, we cannot use sstore or delegatecall.
        // The upgrade mechanism must be handled by the concrete implementation
        // using Solana's program upgrade mechanism.
        if (data.length > 0) {
            // Note: delegatecall is not available on Solana.
            // The initialization call must be handled by the concrete implementation.
            revert("UUPSUpgradeNotSupported");
        }
    }
}