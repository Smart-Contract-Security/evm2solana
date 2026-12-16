// SPDX-License-Identifier: MIT
// OpenZeppelin Contracts (last updated v4.9.0) (utils/structs/EnumerableSet.sol)
// This file was procedurally generated from scripts/generate/templates/EnumerableSet.js.

library EnumerableSet {
    struct Set {
        bytes32[] _values;
        mapping(bytes32 => uint64) _indexes;
    }

    function _add(Set storage set, bytes32 value) private returns (bool) {
        if (!_contains(set, value)) {
            set._values.push(value);
            set._indexes[value] = uint64(set._values.length);
            return true;
        } else {
            return false;
        }
    }

    function _remove(Set storage set, bytes32 value) private returns (bool) {
        uint64 valueIndex = set._indexes[value];

        if (valueIndex != 0) {
            uint64 toDeleteIndex = valueIndex - 1;
            uint64 lastIndex = uint64(set._values.length - 1);

            if (lastIndex != toDeleteIndex) {
                bytes32 lastValue = set._values[lastIndex];

                set._values[toDeleteIndex] = lastValue;
                set._indexes[lastValue] = valueIndex;
            }

            set._values.pop();

            delete set._indexes[value];

            return true;
        } else {
            return false;
        }
    }

    function _contains(Set storage set, bytes32 value) private view returns (bool) {
        return set._indexes[value] != 0;
    }

    function _length(Set storage set) private view returns (uint64) {
        return uint64(set._values.length);
    }

    function _at(Set storage set, uint64 index) private view returns (bytes32) {
        return set._values[index];
    }

    function _values(Set storage set) private view returns (bytes32[] memory) {
        return set._values;
    }

    // Bytes32Set

    struct Bytes32Set {
        Set _inner;
    }

    function add(Bytes32Set storage set, bytes32 value) internal returns (bool) {
        return _add(set._inner, value);
    }

    function remove(Bytes32Set storage set, bytes32 value) internal returns (bool) {
        return _remove(set._inner, value);
    }

    function contains(Bytes32Set storage set, bytes32 value) internal view returns (bool) {
        return _contains(set._inner, value);
    }

    function length(Bytes32Set storage set) internal view returns (uint64) {
        return _length(set._inner);
    }

    function at(Bytes32Set storage set, uint64 index) internal view returns (bytes32) {
        return _at(set._inner, index);
    }

    function values(Bytes32Set storage set) internal view returns (bytes32[] memory) {
        return _values(set._inner);
    }

    // AddressSet

    struct AddressSet {
        Set _inner;
    }

    function add(AddressSet storage set, address value) internal returns (bool) {
        return _add(set._inner, bytes32(uint256(uint160(value))));
    }

    function remove(AddressSet storage set, address value) internal returns (bool) {
        return _remove(set._inner, bytes32(uint256(uint160(value))));
    }

    function contains(AddressSet storage set, address value) internal view returns (bool) {
        return _contains(set._inner, bytes32(uint256(uint160(value))));
    }

    function length(AddressSet storage set) internal view returns (uint64) {
        return _length(set._inner);
    }

    function at(AddressSet storage set, uint64 index) internal view returns (address) {
        return address(uint160(uint256(_at(set._inner, index))));
    }

    function values(AddressSet storage set) internal view returns (address[] memory) {
        bytes32[] memory store = _values(set._inner);
        address[] memory result = new address[](store.length);
        for (uint64 i = 0; i < store.length; i++) {
            result[i] = address(uint160(uint256(store[i])));
        }
        return result;
    }

    // UintSet

    struct UintSet {
        Set _inner;
    }

    function add(UintSet storage set, uint64 value) internal returns (bool) {
        return _add(set._inner, bytes32(uint256(value)));
    }

    function remove(UintSet storage set, uint64 value) internal returns (bool) {
        return _remove(set._inner, bytes32(uint256(value)));
    }

    function contains(UintSet storage set, uint64 value) internal view returns (bool) {
        return _contains(set._inner, bytes32(uint256(value)));
    }

    function length(UintSet storage set) internal view returns (uint64) {
        return _length(set._inner);
    }

    function at(UintSet storage set, uint64 index) internal view returns (uint64) {
        return uint64(uint256(_at(set._inner, index)));
    }

    function values(UintSet storage set) internal view returns (uint64[] memory) {
        bytes32[] memory store = _values(set._inner);
        uint64[] memory result = new uint64[](store.length);
        for (uint64 i = 0; i < store.length; i++) {
            result[i] = uint64(uint256(store[i]));
        }
        return result;
    }
}