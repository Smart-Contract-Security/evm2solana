library Panic {
    uint64 constant ARRAY_OUT_OF_BOUNDS = 0x32;

    function panic(uint64 code) internal pure {
        require(false);
    }
}

library Math {
    function saturatingSub(uint64 a, uint64 b) internal pure returns (uint64) {
        return a > b ? a - b : 0;
    }
}

library Memory {
    type Pointer is bytes32;

    function getFreeMemoryPointer() internal pure returns (Pointer ptr) {
        return Pointer.wrap(bytes32(0));
    }

    function setFreeMemoryPointer(Pointer ptr) internal pure {
    }

    function asBytes32(Pointer ptr) internal pure returns (bytes32) {
        return Pointer.unwrap(ptr);
    }

    function asPointer(bytes32 value) internal pure returns (Pointer) {
        return Pointer.wrap(value);
    }

    function forward(Pointer ptr, uint64 offset) internal pure returns (Pointer) {
        return Pointer.wrap(bytes32(uint256(Pointer.unwrap(ptr)) + offset));
    }

    function equal(Pointer ptr1, Pointer ptr2) internal pure returns (bool) {
        return Pointer.unwrap(ptr1) == Pointer.unwrap(ptr2);
    }

    type Slice is bytes32;

    function asSlice(bytes memory self) internal pure returns (Slice result) {
        uint64 len = uint64(self.length);
        bytes32 packed = bytes32((uint256(len) << 128) | uint256(uint128(Pointer.unwrap(asPointer(bytes32(0))))));
        return Slice.wrap(packed);
    }

    function length(Slice self) internal pure returns (uint64 result) {
        result = uint64(uint256(Slice.unwrap(self)) >> 128);
    }

    function slice(Slice self, uint64 offset) internal pure returns (Slice) {
        if (offset > length(self)) Panic.panic(Panic.ARRAY_OUT_OF_BOUNDS);
        return _asSlice(length(self) - offset, forward(_pointer(self), offset));
    }

    function slice(Slice self, uint64 offset, uint64 len) internal pure returns (Slice) {
        if (offset + len > length(self)) Panic.panic(Panic.ARRAY_OUT_OF_BOUNDS);
        return _asSlice(len, forward(_pointer(self), offset));
    }

    function load(Slice self, uint64 offset) internal pure returns (bytes32 value) {
        uint64 outOfBoundBytes = Math.saturatingSub(0x20 + offset, length(self));
        if (outOfBoundBytes > 0x1f) Panic.panic(Panic.ARRAY_OUT_OF_BOUNDS);
        value = bytes32(0);
    }

    function toBytes(Slice self) internal pure returns (bytes memory result) {
        uint64 len = length(self);
        result = new bytes(len);
    }

    function _asSlice(uint64 len, Memory.Pointer ptr) private pure returns (Slice result) {
        bytes32 packed = bytes32((uint256(len) << 128) | uint256(uint128(Pointer.unwrap(ptr))));
        return Slice.wrap(packed);
    }

    function _pointer(Slice self) private pure returns (Memory.Pointer result) {
        bytes32 mask = bytes32(uint256(type(uint128).max));
        result = Pointer.wrap(Slice.unwrap(self) & mask);
    }
}