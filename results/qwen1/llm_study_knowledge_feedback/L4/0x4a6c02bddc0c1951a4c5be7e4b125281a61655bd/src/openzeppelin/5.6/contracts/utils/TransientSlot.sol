// SPDX-License-Identifier: MIT
// OpenZeppelin Contracts (last updated v5.3.0) (utils/TransientSlot.sol)
// This file was procedurally generated from scripts/generate/templates/TransientSlot.js.
// Ported for Solana via Solang compiler.

library TransientSlot {
    type AddressSlot is bytes32;

    function asAddress(bytes32 slot) internal pure returns (AddressSlot) {
        return AddressSlot.wrap(slot);
    }

    type BooleanSlot is bytes32;

    function asBoolean(bytes32 slot) internal pure returns (BooleanSlot) {
        return BooleanSlot.wrap(slot);
    }

    type Bytes32Slot is bytes32;

    function asBytes32(bytes32 slot) internal pure returns (Bytes32Slot) {
        return Bytes32Slot.wrap(slot);
    }

    type Uint256Slot is bytes32;

    function asUint256(bytes32 slot) internal pure returns (Uint256Slot) {
        return Uint256Slot.wrap(slot);
    }

    type Int256Slot is bytes32;

    function asInt256(bytes32 slot) internal pure returns (Int256Slot) {
        return Int256Slot.wrap(slot);
    }

    mapping(bytes32 => address) private transient_address_storage;
    mapping(bytes32 => bool) private transient_bool_storage;
    mapping(bytes32 => bytes32) private transient_bytes32_storage;
    mapping(bytes32 => uint256) private transient_uint256_storage;
    mapping(bytes32 => int256) private transient_int256_storage;

    function tload(AddressSlot slot) internal view returns (address value) {
        return transient_address_storage[AddressSlot.unwrap(slot)];
    }

    function tstore(AddressSlot slot, address value) internal {
        transient_address_storage[AddressSlot.unwrap(slot)] = value;
    }

    function tload(BooleanSlot slot) internal view returns (bool value) {
        return transient_bool_storage[BooleanSlot.unwrap(slot)];
    }

    function tstore(BooleanSlot slot, bool value) internal {
        transient_bool_storage[BooleanSlot.unwrap(slot)] = value;
    }

    function tload(Bytes32Slot slot) internal view returns (bytes32 value) {
        return transient_bytes32_storage[Bytes32Slot.unwrap(slot)];
    }

    function tstore(Bytes32Slot slot, bytes32 value) internal {
        transient_bytes32_storage[Bytes32Slot.unwrap(slot)] = value;
    }

    function tload(Uint256Slot slot) internal view returns (uint256 value) {
        return transient_uint256_storage[Uint256Slot.unwrap(slot)];
    }

    function tstore(Uint256Slot slot, uint256 value) internal {
        transient_uint256_storage[Uint256Slot.unwrap(slot)] = value;
    }

    function tload(Int256Slot slot) internal view returns (int256 value) {
        return transient_int256_storage[Int256Slot.unwrap(slot)];
    }

    function tstore(Int256Slot slot, int256 value) internal {
        transient_int256_storage[Int256Slot.unwrap(slot)] = value;
    }
}