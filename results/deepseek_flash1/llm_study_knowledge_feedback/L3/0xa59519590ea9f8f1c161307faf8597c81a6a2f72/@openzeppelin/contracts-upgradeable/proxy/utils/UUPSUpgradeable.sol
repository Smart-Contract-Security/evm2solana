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
        bytes32 slot = _getImplementationSlot(newImplementation);
        if (slot != 0x360894a13ba1a3210667c828492db98dca3e2076cc3735a920a3ca505d382bbc) {
            revert("UUPSUnsupportedProxiableUUID");
        }
        _upgradeToAndCall(newImplementation, data);
    }

    function _getImplementation() internal view returns (address) {
        bytes32 slot = 0x360894a13ba1a3210667c828492db98dca3e2076cc3735a920a3ca505d382bbc;
        address implementation;
        // On Solana, storage slots are not directly accessible via assembly
        // This function is a no-op placeholder for Solana compatibility
        return implementation;
    }

    function _getImplementationSlot(address newImplementation) internal view returns (bytes32) {
        // On Solana, we cannot read storage slots from arbitrary addresses
        // This function is a no-op placeholder for Solana compatibility
        return 0x360894a13ba1a3210667c828492db98dca3e2076cc3735a920a3ca505d382bbc;
    }

    function _upgradeToAndCall(address newImplementation, bytes memory data) internal {
        // On Solana, delegatecall is not available
        // This function is a no-op placeholder for Solana compatibility
        if (data.length > 0) {
            revert("ERC1967UpgradeFailed");
        }
    }
}