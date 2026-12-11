// SPDX-License-Identifier: MIT OR Apache-2.0
pragma solidity >=0.8.0;

library EnumerableMapExtended {
    struct Entry {
        bytes32 key;
        bytes32 value;
        bool exists;
    }

    struct UintToBytes32Map {
        bytes32[] _keys;
        mapping(bytes32 => uint256) _indexes;
        mapping(bytes32 => bytes32) _values;
    }

    function keys(
        UintToBytes32Map storage map
    ) internal view returns (uint256[] memory _keys) {
        uint256 _length = map._keys.length;
        _keys = new uint256[](_length);
        for (uint256 i = 0; i < _length; i++) {
            _keys[i] = uint256(map._keys[i]);
        }
    }

    function uint32Keys(
        UintToBytes32Map storage map
    ) internal view returns (uint32[] memory _keys) {
        uint256[] memory uint256keys = keys(map);
        _keys = new uint32[](uint256keys.length);
        for (uint256 i = 0; i < uint256keys.length; i++) {
            _keys[i] = uint32(uint256keys[i]);
        }
    }

    function set(
        UintToBytes32Map storage map,
        uint256 key,
        bytes32 value
    ) internal {
        bytes32 bkey = bytes32(key);
        map._values[bkey] = value;
        if (map._indexes[bkey] == 0) {
            map._keys.push(bkey);
            map._indexes[bkey] = map._keys.length;
        }
    }

    function get(
        UintToBytes32Map storage map,
        uint256 key
    ) internal view returns (bytes32) {
        bytes32 bkey = bytes32(key);
        require(map._indexes[bkey] != 0, "EnumerableMap: nonexistent key");
        return map._values[bkey];
    }

    function tryGet(
        UintToBytes32Map storage map,
        uint256 key
    ) internal view returns (bool, bytes32) {
        bytes32 bkey = bytes32(key);
        if (map._indexes[bkey] == 0) {
            return (false, bytes32(0));
        }
        return (true, map._values[bkey]);
    }

    function remove(
        UintToBytes32Map storage map,
        uint256 key
    ) internal returns (bool) {
        bytes32 bkey = bytes32(key);
        uint256 idx = map._indexes[bkey];
        if (idx == 0) return false;
        uint256 toDeleteIndex = idx - 1;
        uint256 lastIndex = map._keys.length - 1;
        if (lastIndex != toDeleteIndex) {
            bytes32 lastKey = map._keys[lastIndex];
            map._keys[toDeleteIndex] = lastKey;
            map._indexes[lastKey] = idx;
        }
        map._keys.pop();
        delete map._indexes[bkey];
        delete map._values[bkey];
        return true;
    }

    function contains(
        UintToBytes32Map storage map,
        uint256 key
    ) internal view returns (bool) {
        return map._indexes[bytes32(key)] != 0;
    }

    function length(
        UintToBytes32Map storage map
    ) internal view returns (uint256) {
        return map._keys.length;
    }

    function at(
        UintToBytes32Map storage map,
        uint256 index
    ) internal view returns (uint256, bytes32) {
        require(index < map._keys.length, "EnumerableMap: index out of bounds");
        bytes32 key = map._keys[index];
        return (uint256(key), map._values[key]);
    }
}