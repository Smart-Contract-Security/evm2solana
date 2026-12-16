// SPDX-License-Identifier: MIT
pragma solidity ^0.8.13;

struct AddressSet {
    address[] _values;
    mapping(address => uint256) _positions;
}

struct Bytes32Set {
    bytes32[] _values;
    mapping(bytes32 => uint256) _positions;
}

struct Uint256Set {
    uint256[] _values;
    mapping(uint256 => uint256) _positions;
}

struct Int256Set {
    int256[] _values;
    mapping(int256 => uint256) _positions;
}

struct Uint8Set {
    uint256 data;
}

using EnumerableSetLib for AddressSet global;
using EnumerableSetLib for Bytes32Set global;
using EnumerableSetLib for Uint256Set global;
using EnumerableSetLib for Int256Set global;
using EnumerableSetLib for Uint8Set global;

library EnumerableSetLib {
    uint256 internal constant NOT_FOUND = type(uint256).max;

    function length(AddressSet storage set) internal view returns (uint256) {
        return set._values.length;
    }

    function length(Bytes32Set storage set) internal view returns (uint256) {
        return set._values.length;
    }

    function length(Uint256Set storage set) internal view returns (uint256) {
        return set._values.length;
    }

    function length(Int256Set storage set) internal view returns (uint256) {
        return set._values.length;
    }

    function length(Uint8Set storage set) internal view returns (uint256 result) {
        uint256 packed = set.data;
        while (packed != 0) {
            result += 1;
            packed &= packed - 1;
        }
    }

    function contains(AddressSet storage set, address value) internal view returns (bool) {
        require(value != address(0), "ValueIsZeroSentinel");
        return set._positions[value] != 0;
    }

    function contains(Bytes32Set storage set, bytes32 value) internal view returns (bool) {
        require(uint256(value) != 0xfbb67fda52d4bfb8bf, "ValueIsZeroSentinel");
        if (value == bytes32(0)) value = bytes32(uint256(0xfbb67fda52d4bfb8bf));
        return set._positions[value] != 0;
    }

    function contains(Uint256Set storage set, uint256 value) internal view returns (bool) {
        return set._positions[value] != 0;
    }

    function contains(Int256Set storage set, int256 value) internal view returns (bool) {
        return set._positions[value] != 0;
    }

    function contains(Uint8Set storage set, uint8 value) internal view returns (bool) {
        return (set.data & (1 << uint256(value))) != 0;
    }

    function add(AddressSet storage set, address value) internal returns (bool) {
        require(value != address(0), "ValueIsZeroSentinel");
        if (set._positions[value] != 0) return false;
        set._values.push(value);
        set._positions[value] = set._values.length;
        return true;
    }

    function add(Bytes32Set storage set, bytes32 value) internal returns (bool) {
        require(uint256(value) != 0xfbb67fda52d4bfb8bf, "ValueIsZeroSentinel");
        if (value == bytes32(0)) value = bytes32(uint256(0xfbb67fda52d4bfb8bf));
        if (set._positions[value] != 0) return false;
        set._values.push(value);
        set._positions[value] = set._values.length;
        return true;
    }

    function add(Uint256Set storage set, uint256 value) internal returns (bool) {
        if (set._positions[value] != 0) return false;
        set._values.push(value);
        set._positions[value] = set._values.length;
        return true;
    }

    function add(Int256Set storage set, int256 value) internal returns (bool) {
        if (set._positions[value] != 0) return false;
        set._values.push(value);
        set._positions[value] = set._values.length;
        return true;
    }

    function add(Uint8Set storage set, uint8 value) internal returns (bool result) {
        uint256 mask = 1 << uint256(value);
        result = (set.data & mask) == 0;
        set.data |= mask;
    }

    function add(AddressSet storage set, address value, uint256 cap) internal returns (bool result) {
        result = add(set, value);
        if (result && set._values.length > cap) revert("ExceedsCapacity");
    }

    function add(Bytes32Set storage set, bytes32 value, uint256 cap) internal returns (bool result) {
        result = add(set, value);
        if (result && set._values.length > cap) revert("ExceedsCapacity");
    }

    function add(Uint256Set storage set, uint256 value, uint256 cap) internal returns (bool result) {
        result = add(set, value);
        if (result && set._values.length > cap) revert("ExceedsCapacity");
    }

    function add(Int256Set storage set, int256 value, uint256 cap) internal returns (bool result) {
        result = add(set, value);
        if (result && set._values.length > cap) revert("ExceedsCapacity");
    }

    function add(Uint8Set storage set, uint8 value, uint256 cap) internal returns (bool result) {
        result = add(set, value);
        if (result && length(set) > cap) revert("ExceedsCapacity");
    }

    function remove(AddressSet storage set, address value) internal returns (bool) {
        require(value != address(0), "ValueIsZeroSentinel");
        uint256 pos = set._positions[value];
        if (pos == 0) return false;
        uint256 idx = pos - 1;
        uint256 lastIdx = set._values.length - 1;
        if (idx != lastIdx) {
            address lastVal = set._values[lastIdx];
            set._values[idx] = lastVal;
            set._positions[lastVal] = pos;
        }
        set._values.pop();
        delete set._positions[value];
        return true;
    }

    function remove(Bytes32Set storage set, bytes32 value) internal returns (bool) {
        require(uint256(value) != 0xfbb67fda52d4bfb8bf, "ValueIsZeroSentinel");
        if (value == bytes32(0)) value = bytes32(uint256(0xfbb67fda52d4bfb8bf));
        uint256 pos = set._positions[value];
        if (pos == 0) return false;
        uint256 idx = pos - 1;
        uint256 lastIdx = set._values.length - 1;
        if (idx != lastIdx) {
            bytes32 lastVal = set._values[lastIdx];
            set._values[idx] = lastVal;
            set._positions[lastVal] = pos;
        }
        set._values.pop();
        delete set._positions[value];
        return true;
    }

    function remove(Uint256Set storage set, uint256 value) internal returns (bool) {
        uint256 pos = set._positions[value];
        if (pos == 0) return false;
        uint256 idx = pos - 1;
        uint256 lastIdx = set._values.length - 1;
        if (idx != lastIdx) {
            uint256 lastVal = set._values[lastIdx];
            set._values[idx] = lastVal;
            set._positions[lastVal] = pos;
        }
        set._values.pop();
        delete set._positions[value];
        return true;
    }

    function remove(Int256Set storage set, int256 value) internal returns (bool) {
        uint256 pos = set._positions[value];
        if (pos == 0) return false;
        uint256 idx = pos - 1;
        uint256 lastIdx = set._values.length - 1;
        if (idx != lastIdx) {
            int256 lastVal = set._values[lastIdx];
            set._values[idx] = lastVal;
            set._positions[lastVal] = pos;
        }
        set._values.pop();
        delete set._positions[value];
        return true;
    }

    function remove(Uint8Set storage set, uint8 value) internal returns (bool result) {
        uint256 mask = 1 << uint256(value);
        result = (set.data & mask) != 0;
        set.data &= ~mask;
    }

    function update(AddressSet storage set, address value, bool isAdd, uint256 cap) internal returns (bool) {
        return isAdd ? add(set, value, cap) : remove(set, value);
    }

    function update(Bytes32Set storage set, bytes32 value, bool isAdd, uint256 cap) internal returns (bool) {
        return isAdd ? add(set, value, cap) : remove(set, value);
    }

    function update(Uint256Set storage set, uint256 value, bool isAdd, uint256 cap) internal returns (bool) {
        return isAdd ? add(set, value, cap) : remove(set, value);
    }

    function update(Int256Set storage set, int256 value, bool isAdd, uint256 cap) internal returns (bool) {
        return isAdd ? add(set, value, cap) : remove(set, value);
    }

    function update(Uint8Set storage set, uint8 value, bool isAdd, uint256 cap) internal returns (bool) {
        return isAdd ? add(set, value, cap) : remove(set, value);
    }

    function values(AddressSet storage set) internal view returns (address[] memory result) {
        result = new address[](set._values.length);
        for (uint256 i = 0; i < set._values.length; i++) {
            result[i] = set._values[i];
        }
    }

    function values(Bytes32Set storage set) internal view returns (bytes32[] memory result) {
        result = new bytes32[](set._values.length);
        for (uint256 i = 0; i < set._values.length; i++) {
            bytes32 v = set._values[i];
            if (v == bytes32(uint256(0xfbb67fda52d4bfb8bf))) v = bytes32(0);
            result[i] = v;
        }
    }

    function values(Uint256Set storage set) internal view returns (uint256[] memory result) {
        result = new uint256[](set._values.length);
        for (uint256 i = 0; i < set._values.length; i++) {
            result[i] = set._values[i];
        }
    }

    function values(Int256Set storage set) internal view returns (int256[] memory result) {
        result = new int256[](set._values.length);
        for (uint256 i = 0; i < set._values.length; i++) {
            result[i] = set._values[i];
        }
    }

    function values(Uint8Set storage set) internal view returns (uint8[] memory result) {
        uint256 len = length(set);
        result = new uint8[](len);
        uint256 packed = set.data;
        uint256 idx = 0;
        for (uint256 i = 0; i < 256; i++) {
            if ((packed & (1 << i)) != 0) {
                result[idx] = uint8(i);
                idx++;
            }
        }
    }

    function at(AddressSet storage set, uint256 i) internal view returns (address result) {
        require(i < set._values.length, "IndexOutOfBounds");
        return set._values[i];
    }

    function at(Bytes32Set storage set, uint256 i) internal view returns (bytes32 result) {
        require(i < set._values.length, "IndexOutOfBounds");
        result = set._values[i];
        if (result == bytes32(uint256(0xfbb67fda52d4bfb8bf))) result = bytes32(0);
    }

    function at(Uint256Set storage set, uint256 i) internal view returns (uint256 result) {
        require(i < set._values.length, "IndexOutOfBounds");
        return set._values[i];
    }

    function at(Int256Set storage set, uint256 i) internal view returns (int256 result) {
        require(i < set._values.length, "IndexOutOfBounds");
        return set._values[i];
    }

    function at(Uint8Set storage set, uint256 i) internal view returns (uint8 result) {
        uint256 packed = set.data;
        uint256 count = 0;
        for (uint256 j = 0; j < 256; j++) {
            if ((packed & (1 << j)) != 0) {
                if (count == i) return uint8(j);
                count++;
            }
        }
        revert("IndexOutOfBounds");
    }

    function indexOf(AddressSet storage set, address value) internal view returns (uint256 result) {
        require(value != address(0), "ValueIsZeroSentinel");
        uint256 pos = set._positions[value];
        if (pos == 0) return NOT_FOUND;
        return pos - 1;
    }

    function indexOf(Bytes32Set storage set, bytes32 value) internal view returns (uint256 result) {
        require(uint256(value) != 0xfbb67fda52d4bfb8bf, "ValueIsZeroSentinel");
        if (value == bytes32(0)) value = bytes32(uint256(0xfbb67fda52d4bfb8bf));
        uint256 pos = set._positions[value];
        if (pos == 0) return NOT_FOUND;
        return pos - 1;
    }

    function indexOf(Uint256Set storage set, uint256 value) internal view returns (uint256 result) {
        uint256 pos = set._positions[value];
        if (pos == 0) return NOT_FOUND;
        return pos - 1;
    }

    function indexOf(Int256Set storage set, int256 value) internal view returns (uint256 result) {
        uint256 pos = set._positions[value];
        if (pos == 0) return NOT_FOUND;
        return pos - 1;
    }

    function indexOf(Uint8Set storage set, uint8 value) internal view returns (uint256 result) {
        uint256 mask = 1 << uint256(value);
        if ((set.data & mask) == 0) return NOT_FOUND;
        result = 0;
        uint256 below = set.data & (mask - 1);
        while (below != 0) {
            result++;
            below &= below - 1;
        }
    }
}