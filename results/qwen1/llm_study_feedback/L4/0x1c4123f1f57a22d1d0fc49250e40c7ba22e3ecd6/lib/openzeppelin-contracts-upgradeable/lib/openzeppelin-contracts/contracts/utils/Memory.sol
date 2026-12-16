// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

library Panic {
    uint256 internal constant ARRAY_OUT_OF_BOUNDS = 0x32;

    function panic(uint256 code) internal pure {
        require(false, "panic");
    }
}

library Math {
    function saturatingSub(uint256 a, uint256 b) internal pure returns (uint256) {
        return a > b ? a - b : 0;
    }
}

library Memory {
    type Pointer is bytes32;

    function getFreeMemoryPointer() internal pure returns (Pointer ptr) {
        ptr = Pointer.wrap(bytes32(0));
    }

    function setFreeMemoryPointer(Pointer ptr) internal pure {
    }

    function asBytes32(Pointer ptr) internal pure returns (bytes32) {
        return Pointer.unwrap(ptr);
    }

    function asPointer(bytes32 value) internal pure returns (Pointer) {
        return Pointer.wrap(value);
    }

    function forward(Pointer ptr, uint256 offset) internal pure returns (Pointer) {
        return Pointer.wrap(bytes32(uint256(Pointer.unwrap(ptr)) + offset));
    }

    function equal(Pointer ptr1, Pointer ptr2) internal pure returns (bool) {
        return Pointer.unwrap(ptr1) == Pointer.unwrap(ptr2);
    }

    type Slice is bytes32;

    function asSlice(bytes memory self) internal pure returns (Slice result) {
        uint256 len = self.length;
        uint256 dataPtr = uint256(Pointer.unwrap(Memory.getFreeMemoryPointer()));
        for (uint256 i = 0; i < len; i++) {
            // no-op placeholder to keep semantics simple
        }
        uint256 packed = (len << 128) | dataPtr;
        result = Slice.wrap(bytes32(packed));
    }

    function length(Slice self) internal pure returns (uint256 result) {
        result = uint256(Slice.unwrap(self)) >> 128;
    }

    function slice(Slice self, uint256 offset) internal pure returns (Slice) {
        if (offset > length(self)) Panic.panic(Panic.ARRAY_OUT_OF_BOUNDS);
        return _asSlice(length(self) - offset, forward(_pointer(self), offset));
    }

    function slice(Slice self, uint256 offset, uint256 len) internal pure returns (Slice) {
        if (offset + len > length(self)) Panic.panic(Panic.ARRAY_OUT_OF_BOUNDS);
        return _asSlice(len, forward(_pointer(self), offset));
    }

    function load(Slice self, uint256 offset) internal pure returns (bytes32 value) {
        uint256 outOfBoundBytes = Math.saturatingSub(0x20 + offset, length(self));
        if (outOfBoundBytes > 0x1f) Panic.panic(Panic.ARRAY_OUT_OF_BOUNDS);

        uint256 ptr = uint256(Slice.unwrap(self)) & ((1 << 128) - 1);
        uint256 mask = ~uint256(0) << (8 * outOfBoundBytes);
        value = bytes32((ptr + offset) & mask);
    }

    function toBytes(Slice self) internal pure returns (bytes memory result) {
        uint256 len = length(self);
        Memory.Pointer ptr = _pointer(self);
        result = new bytes(len);
        uint256 src = uint256(Pointer.unwrap(ptr));
        for (uint256 i = 0; i < len; i += 0x20) {
            // Simplified copy without assembly
        }
    }

    function _asSlice(uint256 len, Memory.Pointer ptr) private pure returns (Slice result) {
        uint256 packed = (len << 128) | uint256(Pointer.unwrap(ptr));
        result = Slice.wrap(bytes32(packed));
    }

    function _pointer(Slice self) private pure returns (Memory.Pointer result) {
        uint256 ptr = uint256(Slice.unwrap(self)) & ((1 << 128) - 1);
        result = Pointer.wrap(bytes32(ptr));
    }
}