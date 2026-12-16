// SPDX-License-Identifier: MIT OR Apache-2.0
pragma solidity >=0.8.0;

library EnumerableMapExtended {

    struct Entry {
        bytes32 key;
        bytes32 value;
        bool exists;
    }

    struct UintToBytes32Map {
        Entry[] _entries;
        mapping(bytes32 => uint256) _indexes;
    }

    function _set(UintToBytes32Map storage map, bytes32 key, bytes32 value) private returns (bool) {
        if (map._indexes[key] == 0) {
            map._entries.push(Entry({key: key, value: value, exists: true}));
            map._indexes[key] = map._entries.length;
            return true;
        } else {
            uint256 idx = map._indexes[key] - 1;
            map._entries[idx].value = value;
            return false;
        }
    }

    function _remove(UintToBytes32Map storage map, bytes32 key) private returns (bool) {
        uint256 index = map._indexes[key];
        if (index != 0) {
            uint256 toDeleteIndex = index - 1;
            uint256 lastIndex = map._entries.length - 1;
            if (lastIndex != toDeleteIndex) {
                Entry storage lastEntry = map._entries[lastIndex];
                map._entries[toDeleteIndex] = lastEntry;
                map._indexes[lastEntry.key] = index;
            }
            map._entries.pop();
            delete map._indexes[key];
            return true;
        } else {
            return false;
        }
    }

    function _contains(UintToBytes32Map storage map, bytes32 key) private view returns (bool) {
        return map._indexes[key] != 0;
    }

    function _length(UintToBytes32Map storage map) private view returns (uint256) {
        return map._entries.length;
    }

    function _at(UintToBytes32Map storage map, uint256 index) private view returns (bytes32, bytes32) {
        require(index < map._entries.length, "EnumerableMap: index out of bounds");
        Entry storage entry = map._entries[index];
        return (entry.key, entry.value);
    }

    function _tryGet(UintToBytes32Map storage map, bytes32 key) private view returns (bool, bytes32) {
        uint256 index = map._indexes[key];
        if (index == 0) {
            return (false, bytes32(0));
        } else {
            return (true, map._entries[index - 1].value);
        }
    }

    function _get(UintToBytes32Map storage map, bytes32 key) private view returns (bytes32) {
        (bool success, bytes32 value) = _tryGet(map, key);
        require(success, "EnumerableMap: nonexistent key");
        return value;
    }

    function keys(
        UintToBytes32Map storage map
    ) internal view returns (uint256[] memory _keys) {
        uint256 len = _length(map);
        _keys = new uint256[](len);
        for (uint256 i = 0; i < len; i++) {
            (bytes32 k, ) = _at(map, i);
            _keys[i] = uint256(k);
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
        _set(map, bytes32(key), value);
    }

    function get(
        UintToBytes32Map storage map,
        uint256 key
    ) internal view returns (bytes32) {
        return _get(map, bytes32(key));
    }

    function tryGet(
        UintToBytes32Map storage map,
        uint256 key
    ) internal view returns (bool, bytes32) {
        return _tryGet(map, bytes32(key));
    }

    function remove(
        UintToBytes32Map storage map,
        uint256 key
    ) internal returns (bool) {
        return _remove(map, bytes32(key));
    }

    function contains(
        UintToBytes32Map storage map,
        uint256 key
    ) internal view returns (bool) {
        return _contains(map, bytes32(key));
    }

    function length(
        UintToBytes32Map storage map
    ) internal view returns (uint256) {
        return _length(map);
    }

    function at(
        UintToBytes32Map storage map,
        uint256 index
    ) internal view returns (uint256, bytes32) {
        (bytes32 key, bytes32 value) = _at(map, index);
        return (uint256(key), value);
    }
}