// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

library TransientSlot {
    type AddressSlot is bytes32;
    type BooleanSlot is bytes32;
    type Bytes32Slot is bytes32;
    type Uint256Slot is bytes32;
    type Int256Slot is bytes32;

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

    function tloadAddress(AddressSlot) internal pure returns (address value) {
        value = address(0);
    }

    function tstoreAddress(AddressSlot, address) internal pure {
    }

    function tloadBoolean(BooleanSlot) internal pure returns (bool value) {
        value = false;
    }

    function tstoreBoolean(BooleanSlot, bool) internal pure {
    }

    function tloadBytes32(Bytes32Slot) internal pure returns (bytes32 value) {
        value = bytes32(0);
    }

    function tstoreBytes32(Bytes32Slot, bytes32) internal pure {
    }

    function tloadUint256(Uint256Slot) internal pure returns (uint256 value) {
        value = 0;
    }

    function tstoreUint256(Uint256Slot, uint256) internal pure {
    }

    function tloadInt256(Int256Slot) internal pure returns (int256 value) {
        value = 0;
    }

    function tstoreInt256(Int256Slot, int256) internal pure {
    }
}