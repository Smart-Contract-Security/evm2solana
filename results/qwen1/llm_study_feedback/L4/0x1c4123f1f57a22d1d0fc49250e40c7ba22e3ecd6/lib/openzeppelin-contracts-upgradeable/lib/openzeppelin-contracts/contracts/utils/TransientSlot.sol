// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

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

    function tload(AddressSlot slot) internal view returns (address value) {
        bytes32 raw;
        assembly {
            raw := tload(AddressSlot.unwrap(slot))
        }
        value = address(uint160(uint256(raw)));
    }

    function tstore(AddressSlot slot, address value) internal {
        assembly {
            tstore(AddressSlot.unwrap(slot), value)
        }
    }

    function tload(BooleanSlot slot) internal view returns (bool value) {
        bytes32 raw;
        assembly {
            raw := tload(BooleanSlot.unwrap(slot))
        }
        value = raw != bytes32(0);
    }

    function tstore(BooleanSlot slot, bool value) internal {
        bytes32 encoded = value ? bytes32(uint256(1)) : bytes32(0);
        assembly {
            tstore(BooleanSlot.unwrap(slot), encoded)
        }
    }

    function tload(Bytes32Slot slot) internal view returns (bytes32 value) {
        assembly {
            value := tload(Bytes32Slot.unwrap(slot))
        }
    }

    function tstore(Bytes32Slot slot, bytes32 value) internal {
        assembly {
            tstore(Bytes32Slot.unwrap(slot), value)
        }
    }

    function tload(Uint256Slot slot) internal view returns (uint256 value) {
        bytes32 raw;
        assembly {
            raw := tload(Uint256Slot.unwrap(slot))
        }
        value = uint256(raw);
    }

    function tstore(Uint256Slot slot, uint256 value) internal {
        assembly {
            tstore(Uint256Slot.unwrap(slot), value)
        }
    }

    function tload(Int256Slot slot) internal view returns (int256 value) {
        bytes32 raw;
        assembly {
            raw := tload(Int256Slot.unwrap(slot))
        }
        value = int256(uint256(raw));
    }

    function tstore(Int256Slot slot, int256 value) internal {
        assembly {
            tstore(Int256Slot.unwrap(slot), value)
        }
    }
}