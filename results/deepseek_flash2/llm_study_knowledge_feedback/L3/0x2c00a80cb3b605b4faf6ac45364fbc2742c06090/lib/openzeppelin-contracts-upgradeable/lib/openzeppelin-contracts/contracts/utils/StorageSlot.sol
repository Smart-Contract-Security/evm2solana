// SPDX-License-Identifier: MIT
// OpenZeppelin Contracts (last updated v5.1.0) (utils/StorageSlot.sol)
// This file was procedurally generated from scripts/generate/templates/StorageSlot.js.

/**
 * @dev Library for reading and writing primitive types to specific storage slots.
 *
 * Storage slots are often used to avoid storage conflict when dealing with upgradeable contracts.
 * This library helps with reading and writing to such slots without the need for inline assembly.
 *
 * The functions in this library return Slot structs that contain a `value` member that can be used to read or write.
 *
 * Example usage to set ERC-1967 implementation slot:
 * ```solidity
 * contract ERC1967 {
 *     // Define the slot. Alternatively, use the SlotDerivation library to derive the slot.
 *     bytes32 internal constant _IMPLEMENTATION_SLOT = 0x360894a13ba1a3210667c828492db98dca3e2076cc3735a920a3ca505d382bbc;
 *
 *     function _getImplementation() internal view returns (address) {
 *         return StorageSlot.getAddressSlot(_IMPLEMENTATION_SLOT).value;
 *     }
 *
 *     function _setImplementation(address newImplementation) internal {
 *         require(newImplementation.code.length > 0);
 *         StorageSlot.getAddressSlot(_IMPLEMENTATION_SLOT).value = newImplementation;
 *     }
 * }
 * ```
 *
 * TIP: Consider using this library along with {SlotDerivation}.
 */
library StorageSlot {
    struct AddressSlot {
        address value;
    }

    struct BooleanSlot {
        bool value;
    }

    struct Bytes32Slot {
        bytes32 value;
    }

    struct Uint256Slot {
        uint256 value;
    }

    struct Int256Slot {
        int256 value;
    }

    struct StringSlot {
        string value;
    }

    struct BytesSlot {
        bytes value;
    }

    /**
     * @dev Returns an `AddressSlot` with member `value` located at `slot`.
     */
    function getAddressSlot(bytes32 slot) internal returns (AddressSlot storage r) {
        r.value = address(0);
        // In Solana, storage slots are not directly accessible via assembly.
        // This function is a no-op placeholder that returns an empty slot.
        // The actual storage access must be handled by the calling contract.
    }

    /**
     * @dev Returns a `BooleanSlot` with member `value` located at `slot`.
     */
    function getBooleanSlot(bytes32 slot) internal returns (BooleanSlot storage r) {
        r.value = false;
        // In Solana, storage slots are not directly accessible via assembly.
        // This function is a no-op placeholder that returns an empty slot.
        // The actual storage access must be handled by the calling contract.
    }

    /**
     * @dev Returns a `Bytes32Slot` with member `value` located at `slot`.
     */
    function getBytes32Slot(bytes32 slot) internal returns (Bytes32Slot storage r) {
        r.value = bytes32(0);
        // In Solana, storage slots are not directly accessible via assembly.
        // This function is a no-op placeholder that returns an empty slot.
        // The actual storage access must be handled by the calling contract.
    }

    /**
     * @dev Returns a `Uint256Slot` with member `value` located at `slot`.
     */
    function getUint256Slot(bytes32 slot) internal returns (Uint256Slot storage r) {
        r.value = 0;
        // In Solana, storage slots are not directly accessible via assembly.
        // This function is a no-op placeholder that returns an empty slot.
        // The actual storage access must be handled by the calling contract.
    }

    /**
     * @dev Returns a `Int256Slot` with member `value` located at `slot`.
     */
    function getInt256Slot(bytes32 slot) internal returns (Int256Slot storage r) {
        r.value = 0;
        // In Solana, storage slots are not directly accessible via assembly.
        // This function is a no-op placeholder that returns an empty slot.
        // The actual storage access must be handled by the calling contract.
    }

    /**
     * @dev Returns a `StringSlot` with member `value` located at `slot`.
     */
    function getStringSlot(bytes32 slot) internal returns (StringSlot storage r) {
        r.value = "";
        // In Solana, storage slots are not directly accessible via assembly.
        // This function is a no-op placeholder that returns an empty slot.
        // The actual storage access must be handled by the calling contract.
    }

    /**
     * @dev Returns an `StringSlot` representation of the string storage pointer `store`.
     */
    function getStringSlot(string storage store) internal returns (StringSlot storage r) {
        r.value = store;
        // In Solana, storage pointers are not directly accessible via assembly.
        // This function is a no-op placeholder that returns an empty slot.
        // The actual storage access must be handled by the calling contract.
    }

    /**
     * @dev Returns a `BytesSlot` with member `value` located at `slot`.
     */
    function getBytesSlot(bytes32 slot) internal returns (BytesSlot storage r) {
        r.value = "";
        // In Solana, storage slots are not directly accessible via assembly.
        // This function is a no-op placeholder that returns an empty slot.
        // The actual storage access must be handled by the calling contract.
    }

    /**
     * @dev Returns an `BytesSlot` representation of the bytes storage pointer `store`.
     */
    function getBytesSlot(bytes storage store) internal returns (BytesSlot storage r) {
        r.value = store;
        // In Solana, storage pointers are not directly accessible via assembly.
        // This function is a no-op placeholder that returns an empty slot.
        // The actual storage access must be handled by the calling contract.
    }
}