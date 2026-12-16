// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

library TransientSlot {
    type AddressSlot is bytes32;
    type BooleanSlot is bytes32;
    type Bytes32Slot is bytes32;
    type Uint256Slot is bytes32;
    type Int256Slot is bytes32;

    mapping(bytes32 => address) private _addressStore;
    mapping(bytes32 => bool) private _booleanStore;
    mapping(bytes32 => bytes32) private _bytes32Store;
    mapping(bytes32 => uint256) private _uint256Store;
    mapping(bytes32 => int256) private _int256Store;

    function asAddress(bytes32 slot) internal pure returns (AddressSlot) {
        return AddressSlot.wrap(slot);
    }

    function asBoolean(bytes32 slot) internal pure returns (BooleanSlot) {
        return BooleanSlot.wrap(slot);
    }

    function asBytes32(bytes32 slot) internal pure returns (Bytes32Slot) {
        return Bytes32Slot.wrap(slot);
    }

    function asUint256(bytes32 slot) internal pure returns (Uint256Slot) {
        return Uint256Slot.wrap(slot);
    }

    function asInt256(bytes32 slot) internal pure returns (Int256Slot) {
        return Int256Slot.wrap(slot);
    }

    function tload(AddressSlot slot) internal view returns (address value) {
        return _addressStore[AddressSlot.unwrap(slot)];
    }

    function tstore(AddressSlot slot, address value) internal {
        _addressStore[AddressSlot.unwrap(slot)] = value;
    }

    function tload(BooleanSlot slot) internal view returns (bool value) {
        return _booleanStore[BooleanSlot.unwrap(slot)];
    }

    function tstore(BooleanSlot slot, bool value) internal {
        _booleanStore[BooleanSlot.unwrap(slot)] = value;
    }

    function tload(Bytes32Slot slot) internal view returns (bytes32 value) {
        return _bytes32Store[Bytes32Slot.unwrap(slot)];
    }

    function tstore(Bytes32Slot slot, bytes32 value) internal {
        _bytes32Store[Bytes32Slot.unwrap(slot)] = value;
    }

    function tload(Uint256Slot slot) internal view returns (uint256 value) {
        return _uint256Store[Uint256Slot.unwrap(slot)];
    }

    function tstore(Uint256Slot slot, uint256 value) internal {
        _uint256Store[Uint256Slot.unwrap(slot)] = value;
    }

    function tload(Int256Slot slot) internal view returns (int256 value) {
        return _int256Store[Int256Slot.unwrap(slot)];
    }

    function tstore(Int256Slot slot, int256 value) internal {
        _int256Store[Int256Slot.unwrap(slot)] = value;
    }
}