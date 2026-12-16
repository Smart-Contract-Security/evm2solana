// SPDX-License-Identifier: MIT

struct AddressSet {
    address[] _values;
}

struct Bytes32Set {
    bytes32[] _values;
}

struct Uint256Set {
    uint64[] _values;
}

struct Int256Set {
    int64[] _values;
}

struct Uint8Set {
    uint64 data;
}

using EnumerableSetLib for AddressSet global;
using EnumerableSetLib for Bytes32Set global;
using EnumerableSetLib for Uint256Set global;
using EnumerableSetLib for Int256Set global;
using EnumerableSetLib for Uint8Set global;

library EnumerableSetLib {

    uint64 internal constant NOT_FOUND = type(uint64).max;

    function length(AddressSet storage set) internal view returns (uint64 result) {
        result = uint64(set._values.length);
    }

    function length(Bytes32Set storage set) internal view returns (uint64 result) {
        result = uint64(set._values.length);
    }

    function length(Uint256Set storage set) internal view returns (uint64 result) {
        result = uint64(set._values.length);
    }

    function length(Int256Set storage set) internal view returns (uint64 result) {
        result = uint64(set._values.length);
    }

    function length(Uint8Set storage set) internal view returns (uint64 result) {
        uint64 packed = set.data;
        result = 0;
        while (packed != 0) {
            result += 1;
            packed &= packed - 1;
        }
    }

    function contains(AddressSet storage set, address value) internal view returns (bool result) {
        result = false;
        for (uint64 i = 0; i < set._values.length; i++) {
            if (set._values[i] == value) {
                result = true;
                break;
            }
        }
    }

    function contains(Bytes32Set storage set, bytes32 value) internal view returns (bool result) {
        result = false;
        for (uint64 i = 0; i < set._values.length; i++) {
            if (set._values[i] == value) {
                result = true;
                break;
            }
        }
    }

    function contains(Uint256Set storage set, uint64 value) internal view returns (bool result) {
        result = false;
        for (uint64 i = 0; i < set._values.length; i++) {
            if (set._values[i] == value) {
                result = true;
                break;
            }
        }
    }

    function contains(Int256Set storage set, int64 value) internal view returns (bool result) {
        result = false;
        for (uint64 i = 0; i < set._values.length; i++) {
            if (set._values[i] == value) {
                result = true;
                break;
            }
        }
    }

    function contains(Uint8Set storage set, uint8 value) internal view returns (bool result) {
        result = ((set.data >> uint64(value)) & 1) == 1;
    }

    function add(AddressSet storage set, address value) internal returns (bool result) {
        if (!contains(set, value)) {
            set._values.push(value);
            result = true;
        } else {
            result = false;
        }
    }

    function add(Bytes32Set storage set, bytes32 value) internal returns (bool result) {
        if (!contains(set, value)) {
            set._values.push(value);
            result = true;
        } else {
            result = false;
        }
    }

    function add(Uint256Set storage set, uint64 value) internal returns (bool result) {
        if (!contains(set, value)) {
            set._values.push(value);
            result = true;
        } else {
            result = false;
        }
    }

    function add(Int256Set storage set, int64 value) internal returns (bool result) {
        if (!contains(set, value)) {
            set._values.push(value);
            result = true;
        } else {
            result = false;
        }
    }

    function add(Uint8Set storage set, uint8 value) internal returns (bool result) {
        uint64 mask = uint64(1) << uint64(value);
        result = (set.data & mask) == 0;
        set.data |= mask;
    }

    function add(AddressSet storage set, address value, uint64 cap) internal returns (bool result) {
        result = add(set, value);
        if (result && length(set) > cap) {
            revert();
        }
    }

    function add(Bytes32Set storage set, bytes32 value, uint64 cap) internal returns (bool result) {
        result = add(set, value);
        if (result && length(set) > cap) {
            revert();
        }
    }

    function add(Uint256Set storage set, uint64 value, uint64 cap) internal returns (bool result) {
        result = add(set, value);
        if (result && length(set) > cap) {
            revert();
        }
    }

    function add(Int256Set storage set, int64 value, uint64 cap) internal returns (bool result) {
        result = add(set, value);
        if (result && length(set) > cap) {
            revert();
        }
    }

    function add(Uint8Set storage set, uint8 value, uint64 cap) internal returns (bool result) {
        result = add(set, value);
        if (result && length(set) > cap) {
            revert();
        }
    }

    function remove(AddressSet storage set, address value) internal returns (bool result) {
        result = false;
        for (uint64 i = 0; i < set._values.length; i++) {
            if (set._values[i] == value) {
                set._values[i] = set._values[set._values.length - 1];
                set._values.pop();
                result = true;
                break;
            }
        }
    }

    function remove(Bytes32Set storage set, bytes32 value) internal returns (bool result) {
        result = false;
        for (uint64 i = 0; i < set._values.length; i++) {
            if (set._values[i] == value) {
                set._values[i] = set._values[set._values.length - 1];
                set._values.pop();
                result = true;
                break;
            }
        }
    }

    function remove(Uint256Set storage set, uint64 value) internal returns (bool result) {
        result = false;
        for (uint64 i = 0; i < set._values.length; i++) {
            if (set._values[i] == value) {
                set._values[i] = set._values[set._values.length - 1];
                set._values.pop();
                result = true;
                break;
            }
        }
    }

    function remove(Int256Set storage set, int64 value) internal returns (bool result) {
        result = false;
        for (uint64 i = 0; i < set._values.length; i++) {
            if (set._values[i] == value) {
                set._values[i] = set._values[set._values.length - 1];
                set._values.pop();
                result = true;
                break;
            }
        }
    }

    function remove(Uint8Set storage set, uint8 value) internal returns (bool result) {
        uint64 mask = uint64(1) << uint64(value);
        result = (set.data & mask) != 0;
        set.data &= ~mask;
    }

    function update(AddressSet storage set, address value, bool isAdd, uint64 cap) internal returns (bool) {
        return isAdd ? add(set, value, cap) : remove(set, value);
    }

    function update(Bytes32Set storage set, bytes32 value, bool isAdd, uint64 cap) internal returns (bool) {
        return isAdd ? add(set, value, cap) : remove(set, value);
    }

    function update(Uint256Set storage set, uint64 value, bool isAdd, uint64 cap) internal returns (bool) {
        return isAdd ? add(set, value, cap) : remove(set, value);
    }

    function update(Int256Set storage set, int64 value, bool isAdd, uint64 cap) internal returns (bool) {
        return isAdd ? add(set, value, cap) : remove(set, value);
    }

    function update(Uint8Set storage set, uint8 value, bool isAdd, uint64 cap) internal returns (bool) {
        return isAdd ? add(set, value, cap) : remove(set, value);
    }

    function values(AddressSet storage set) internal view returns (address[] memory result) {
        result = new address[](set._values.length);
        for (uint64 i = 0; i < set._values.length; i++) {
            result[i] = set._values[i];
        }
    }

    function values(Bytes32Set storage set) internal view returns (bytes32[] memory result) {
        result = new bytes32[](set._values.length);
        for (uint64 i = 0; i < set._values.length; i++) {
            result[i] = set._values[i];
        }
    }

    function values(Uint256Set storage set) internal view returns (uint64[] memory result) {
        result = new uint64[](set._values.length);
        for (uint64 i = 0; i < set._values.length; i++) {
            result[i] = set._values[i];
        }
    }

    function values(Int256Set storage set) internal view returns (int64[] memory result) {
        result = new int64[](set._values.length);
        for (uint64 i = 0; i < set._values.length; i++) {
            result[i] = set._values[i];
        }
    }

    function values(Uint8Set storage set) internal view returns (uint8[] memory result) {
        uint64 count = 0;
        uint64 temp = set.data;
        while (temp != 0) {
            count++;
            temp &= temp - 1;
        }
        result = new uint8[](count);
        uint64 idx = 0;
        for (uint64 i = 0; i < 256; i++) {
            if (((set.data >> i) & 1) == 1) {
                result[idx] = uint8(i);
                idx++;
            }
        }
    }

    function at(AddressSet storage set, uint64 i) internal view returns (address result) {
        require(i < set._values.length);
        result = set._values[i];
    }

    function at(Bytes32Set storage set, uint64 i) internal view returns (bytes32 result) {
        require(i < set._values.length);
        result = set._values[i];
    }

    function at(Uint256Set storage set, uint64 i) internal view returns (uint64 result) {
        require(i < set._values.length);
        result = set._values[i];
    }

    function at(Int256Set storage set, uint64 i) internal view returns (int64 result) {
        require(i < set._values.length);
        result = set._values[i];
    }

    function at(Uint8Set storage set, uint64 i) internal view returns (uint8 result) {
        require(i < 256);
        uint64 count = 0;
        for (uint64 j = 0; j < 256; j++) {
            if (((set.data >> j) & 1) == 1) {
                if (count == i) {
                    return uint8(j);
                }
                count++;
            }
        }
        revert();
    }

    function indexOf(AddressSet storage set, address value) internal view returns (uint64 result) {
        result = NOT_FOUND;
        for (uint64 i = 0; i < set._values.length; i++) {
            if (set._values[i] == value) {
                result = i;
                break;
            }
        }
    }

    function indexOf(Bytes32Set storage set, bytes32 value) internal view returns (uint64 result) {
        result = NOT_FOUND;
        for (uint64 i = 0; i < set._values.length; i++) {
            if (set._values[i] == value) {
                result = i;
                break;
            }
        }
    }

    function indexOf(Uint256Set storage set, uint64 value) internal view returns (uint64 result) {
        result = NOT_FOUND;
        for (uint64 i = 0; i < set._values.length; i++) {
            if (set._values[i] == value) {
                result = i;
                break;
            }
        }
    }

    function indexOf(Int256Set storage set, int64 value) internal view returns (uint64 result) {
        result = NOT_FOUND;
        for (uint64 i = 0; i < set._values.length; i++) {
            if (set._values[i] == value) {
                result = i;
                break;
            }
        }
    }

    function indexOf(Uint8Set storage set, uint8 value) internal view returns (uint64 result) {
        result = NOT_FOUND;
        if (((set.data >> uint64(value)) & 1) == 1) {
            uint64 count = 0;
            for (uint64 i = 0; i < uint64(value); i++) {
                if (((set.data >> i) & 1) == 1) {
                    count++;
                }
            }
            result = count;
        }
    }
}