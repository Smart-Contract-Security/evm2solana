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

    type Uint64Slot is bytes32;

    function asUint64(bytes32 slot) internal pure returns (Uint64Slot) {
        return Uint64Slot.wrap(slot);
    }

    type Int64Slot is bytes32;

    function asInt64(bytes32 slot) internal pure returns (Int64Slot) {
        return Int64Slot.wrap(slot);
    }

    mapping(bytes32 => address) private transient_address_store;
    mapping(bytes32 => bool) private transient_bool_store;
    mapping(bytes32 => bytes32) private transient_bytes32_store;
    mapping(bytes32 => uint64) private transient_uint64_store;
    mapping(bytes32 => int64) private transient_int64_store;

    function tload(AddressSlot slot) internal view returns (address value) {
        value = transient_address_store[AddressSlot.unwrap(slot)];
    }

    function tstore(AddressSlot slot, address value) internal {
        transient_address_store[AddressSlot.unwrap(slot)] = value;
    }

    function tload(BooleanSlot slot) internal view returns (bool value) {
        value = transient_bool_store[BooleanSlot.unwrap(slot)];
    }

    function tstore(BooleanSlot slot, bool value) internal {
        transient_bool_store[BooleanSlot.unwrap(slot)] = value;
    }

    function tload(Bytes32Slot slot) internal view returns (bytes32 value) {
        value = transient_bytes32_store[Bytes32Slot.unwrap(slot)];
    }

    function tstore(Bytes32Slot slot, bytes32 value) internal {
        transient_bytes32_store[Bytes32Slot.unwrap(slot)] = value;
    }

    function tload(Uint64Slot slot) internal view returns (uint64 value) {
        value = transient_uint64_store[Uint64Slot.unwrap(slot)];
    }

    function tstore(Uint64Slot slot, uint64 value) internal {
        transient_uint64_store[Uint64Slot.unwrap(slot)] = value;
    }

    function tload(Int64Slot slot) internal view returns (int64 value) {
        value = transient_int64_store[Int64Slot.unwrap(slot)];
    }

    function tstore(Int64Slot slot, int64 value) internal {
        transient_int64_store[Int64Slot.unwrap(slot)] = value;
    }
}