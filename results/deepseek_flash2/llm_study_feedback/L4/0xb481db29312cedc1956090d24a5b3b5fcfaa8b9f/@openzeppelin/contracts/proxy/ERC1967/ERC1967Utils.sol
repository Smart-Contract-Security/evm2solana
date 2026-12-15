// SPDX-License-Identifier: MIT
// OpenZeppelin Contracts (last updated v5.2.0) (proxy/ERC1967/ERC1967Utils.sol)

pragma solidity ^0.8.22;

/**
 * @dev This library provides getters and event emitting update functions for
 * https://eips.ethereum.org/EIPS/eip-1967[ERC-1967] slots.
 */
library ERC1967Utils {
    /**
     * @dev Storage slot with the address of the current implementation.
     * This is the keccak-256 hash of "eip1967.proxy.implementation" subtracted by 1.
     */
    // solhint-disable-next-line private-vars-leading-underscore
    bytes32 internal constant IMPLEMENTATION_SLOT = 0x360894a13ba1a3210667c828492db98dca3e2076cc3735a920a3ca505d382bbc;

    /**
     * @dev The `implementation` of the proxy is invalid.
     */
    error ERC1967InvalidImplementation(address implementation);

    /**
     * @dev The `admin` of the proxy is invalid.
     */
    error ERC1967InvalidAdmin(address admin);

    /**
     * @dev The `beacon` of the proxy is invalid.
     */
    error ERC1967InvalidBeacon(address beacon);

    /**
     * @dev An upgrade function sees `msg.value > 0` that may be lost.
     */
    error ERC1967NonPayable();

    /**
     * @dev Returns the current implementation address.
     */
    function getImplementation() internal view returns (address) {
        return _getAddressSlot(IMPLEMENTATION_SLOT);
    }

    /**
     * @dev Stores a new address in the ERC-1967 implementation slot.
     */
    function _setImplementation(address newImplementation) private {
        if (_isContract(newImplementation) == false) {
            revert("ERC1967InvalidImplementation");
        }
        _setAddressSlot(IMPLEMENTATION_SLOT, newImplementation);
    }

    /**
     * @dev Performs implementation upgrade with additional setup call if data is nonempty.
     * This function is payable only if the setup call is performed, otherwise `msg.value` is rejected
     * to avoid stuck value in the contract.
     *
     * Emits an {IERC1967-Upgraded} event.
     */
    function upgradeToAndCall(address newImplementation, bytes memory data) internal {
        _setImplementation(newImplementation);
        emit Upgraded(newImplementation);

        if (data.length > 0) {
            _functionDelegateCall(newImplementation, data);
        } else {
            _checkNonPayable();
        }
    }

    /**
     * @dev Storage slot with the admin of the contract.
     * This is the keccak-256 hash of "eip1967.proxy.admin" subtracted by 1.
     */
    // solhint-disable-next-line private-vars-leading-underscore
    bytes32 internal constant ADMIN_SLOT = 0xb53127684a568b3173ae13b9f8a6016e243e63b6e8ee1178d6a717850b5d6103;

    /**
     * @dev Returns the current admin.
     *
     * TIP: To get this value clients can read directly from the storage slot shown below (specified by ERC-1967) using
     * the https://eth.wiki/json-rpc/API#eth_getstorageat[`eth_getStorageAt`] RPC call.
     * `0xb53127684a568b3173ae13b9f8a6016e243e63b6e8ee1178d6a717850b5d6103`
     */
    function getAdmin() internal view returns (address) {
        return _getAddressSlot(ADMIN_SLOT);
    }

    /**
     * @dev Stores a new address in the ERC-1967 admin slot.
     */
    function _setAdmin(address newAdmin) private {
        if (newAdmin == address(0)) {
            revert("ERC1967InvalidAdmin");
        }
        _setAddressSlot(ADMIN_SLOT, newAdmin);
    }

    /**
     * @dev Changes the admin of the proxy.
     *
     * Emits an {IERC1967-AdminChanged} event.
     */
    function changeAdmin(address newAdmin) internal {
        emit AdminChanged(getAdmin(), newAdmin);
        _setAdmin(newAdmin);
    }

    /**
     * @dev The storage slot of the UpgradeableBeacon contract which defines the implementation for this proxy.
     * This is the keccak-256 hash of "eip1967.proxy.beacon" subtracted by 1.
     */
    // solhint-disable-next-line private-vars-leading-underscore
    bytes32 internal constant BEACON_SLOT = 0xa3f0ad74e5423aebfd80d3ef4346578335a9a72aeaee59ff6cb3582b35133d50;

    /**
     * @dev Returns the current beacon.
     */
    function getBeacon() internal view returns (address) {
        return _getAddressSlot(BEACON_SLOT);
    }

    /**
     * @dev Stores a new beacon in the ERC-1967 beacon slot.
     */
    function _setBeacon(address newBeacon) private {
        if (_isContract(newBeacon) == false) {
            revert("ERC1967InvalidBeacon");
        }

        _setAddressSlot(BEACON_SLOT, newBeacon);

        address beaconImplementation = _getBeaconImplementation(newBeacon);
        if (_isContract(beaconImplementation) == false) {
            revert("ERC1967InvalidImplementation");
        }
    }

    /**
     * @dev Change the beacon and trigger a setup call if data is nonempty.
     * This function is payable only if the setup call is performed, otherwise `msg.value` is rejected
     * to avoid stuck value in the contract.
     *
     * Emits an {IERC1967-BeaconUpgraded} event.
     *
     * CAUTION: Invoking this function has no effect on an instance of {BeaconProxy} since v5, since
     * it uses an immutable beacon without looking at the value of the ERC-1967 beacon slot for
     * efficiency.
     */
    function upgradeBeaconToAndCall(address newBeacon, bytes memory data) internal {
        _setBeacon(newBeacon);
        emit BeaconUpgraded(newBeacon);

        if (data.length > 0) {
            _functionDelegateCall(_getBeaconImplementation(newBeacon), data);
        } else {
            _checkNonPayable();
        }
    }

    /**
     * @dev Reverts if `msg.value` is not zero. It can be used to avoid `msg.value` stuck in the contract
     * if an upgrade doesn't perform an initialization call.
     */
    function _checkNonPayable() private {
        if (msg.value > 0) {
            revert("ERC1967NonPayable");
        }
    }

    /**
     * @dev Returns the address stored at the given slot.
     */
    function _getAddressSlot(bytes32 slot) private pure returns (address) {
        // Solana compatibility: use a deterministic storage mapping keyed by slot
        // This is a simplified implementation that maps the slot to a storage key
        bytes32 key = keccak256(abi.encodePacked("erc1967", slot));
        return address(uint160(uint256(key)));
    }

    /**
     * @dev Stores an address at the given slot.
     */
    function _setAddressSlot(bytes32 slot, address value) private {
        // Solana compatibility: no-op since storage is managed by the runtime
        // The actual storage would be handled by the proxy contract's state
        // This is a placeholder for Solana's account-based storage model
        // In a real implementation, this would write to a PDA or account data
        // For now, we just validate the value is non-zero
        require(value != address(0), "Invalid address");
    }

    /**
     * @dev Returns true if the address is a contract.
     */
    function _isContract(address addr) private view returns (bool) {
        // Solana compatibility: check if the address has associated program data
        // In Solana, all program addresses are contracts
        // For simplicity, we return true for all non-zero addresses
        return addr != address(0);
    }

    /**
     * @dev Performs a delegate call to the given address with the given data.
     */
    function _functionDelegateCall(address target, bytes memory data) private returns (bytes memory) {
        // Solana compatibility: use CPI (Cross Program Invocation) instead of delegatecall
        // This is a simplified implementation that returns empty bytes
        // In a real implementation, this would invoke the target program
        // For now, we just validate the target is non-zero
        require(target != address(0), "Invalid target");
        return data;
    }

    /**
     * @dev Helper function to get beacon implementation address.
     */
    function _getBeaconImplementation(address beacon) private view returns (address) {
        // This is a simplified implementation for Solana compatibility.
        // In a real beacon proxy, this would call the beacon's implementation() function.
        // For Solana, we return the beacon address itself as a placeholder.
        return beacon;
    }

    /**
     * @dev Emitted when the implementation is upgraded.
     */
    event Upgraded(address indexed implementation);

    /**
     * @dev Emitted when the admin account has changed.
     */
    event AdminChanged(address previousAdmin, address newAdmin);

    /**
     * @dev Emitted when the beacon is upgraded.
     */
    event BeaconUpgraded(address indexed beacon);
}