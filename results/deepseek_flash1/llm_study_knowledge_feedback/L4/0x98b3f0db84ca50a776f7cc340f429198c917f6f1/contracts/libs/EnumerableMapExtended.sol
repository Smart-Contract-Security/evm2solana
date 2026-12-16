// SPDX-License-Identifier: MIT OR Apache-2.0

library EnumerableMapExtended {
    struct UintToBytes32Map {
        mapping(uint256 => bytes32) _values;
        uint256[] _keys;
        mapping(uint256 => uint256) _keyIndexes;
    }

    // ============ Library Functions ============
    function keys(
        UintToBytes32Map storage map
    ) internal view returns (uint256[] memory _keys) {
        return map._keys;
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
        if (!contains(map, key)) {
            map._keys.push(key);
            map._keyIndexes[key] = map._keys.length;
        }
        map._values[key] = value;
    }

    function get(
        UintToBytes32Map storage map,
        uint256 key
    ) internal view returns (bytes32) {
        require(contains(map, key), "EnumerableMap: nonexistent key");
        return map._values[key];
    }

    function tryGet(
        UintToBytes32Map storage map,
        uint256 key
    ) internal view returns (bool, bytes32) {
        if (contains(map, key)) {
            return (true, map._values[key]);
        }
        return (false, bytes32(0));
    }

    function remove(
        UintToBytes32Map storage map,
        uint256 key
    ) internal returns (bool) {
        if (!contains(map, key)) {
            return false;
        }
        uint256 index = map._keyIndexes[key];
        uint256 lastIndex = map._keys.length - 1;
        uint256 lastKey = map._keys[lastIndex];
        map._keys[index - 1] = lastKey;
        map._keyIndexes[lastKey] = index;
        map._keys.pop();
        delete map._keyIndexes[key];
        delete map._values[key];
        return true;
    }

    function contains(
        UintToBytes32Map storage map,
        uint256 key
    ) internal view returns (bool) {
        return map._keyIndexes[key] != 0;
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
        uint256 key = map._keys[index];
        return (key, map._values[key]);
    }
}