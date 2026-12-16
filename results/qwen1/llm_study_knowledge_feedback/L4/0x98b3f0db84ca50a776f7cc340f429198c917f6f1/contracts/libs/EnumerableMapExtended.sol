// SPDX-License-Identifier: MIT OR Apache-2.0

library EnumerableMapExtended {
    struct Entry {
        bytes32 key;
        bytes32 value;
        bool exists;
    }

    struct UintToBytes32Map {
        Entry[] _entries;
        mapping(bytes32 => uint64) _indexes;
    }

    function keys(
        UintToBytes32Map storage map
    ) internal view returns (uint64[] memory _keys) {
        uint64 _length = uint64(map._entries.length);
        _keys = new uint64[](_length);
        for (uint64 i = 0; i < _length; i++) {
            _keys[i] = uint64(uint256(map._entries[i].key));
        }
    }

    function uint32Keys(
        UintToBytes32Map storage map
    ) internal view returns (uint32[] memory _keys) {
        uint64[] memory uint64keys = keys(map);
        _keys = new uint32[](uint64keys.length);
        for (uint64 i = 0; i < uint64keys.length; i++) {
            _keys[i] = uint32(uint64keys[i]);
        }
    }

    function set(
        UintToBytes32Map storage map,
        uint64 key,
        bytes32 value
    ) internal {
        bytes32 bkey = bytes32(uint256(key));
        if (map._indexes[bkey] == 0) {
            map._entries.push(Entry(bkey, value, true));
            map._indexes[bkey] = uint64(map._entries.length);
        } else {
            map._entries[map._indexes[bkey] - 1].value = value;
        }
    }

    function get(
        UintToBytes32Map storage map,
        uint64 key
    ) internal view returns (bytes32) {
        bytes32 bkey = bytes32(uint256(key));
        uint64 index = map._indexes[bkey];
        require(index != 0);
        return map._entries[index - 1].value;
    }

    function tryGet(
        UintToBytes32Map storage map,
        uint64 key
    ) internal view returns (bool, bytes32) {
        bytes32 bkey = bytes32(uint256(key));
        uint64 index = map._indexes[bkey];
        if (index == 0) {
            return (false, bytes32(0));
        }
        return (true, map._entries[index - 1].value);
    }

    function remove(
        UintToBytes32Map storage map,
        uint64 key
    ) internal returns (bool) {
        bytes32 bkey = bytes32(uint256(key));
        uint64 index = map._indexes[bkey];
        if (index == 0) {
            return false;
        }
        uint64 toDeleteIndex = index - 1;
        uint64 lastIndex = uint64(map._entries.length) - 1;
        if (toDeleteIndex != lastIndex) {
            Entry storage lastEntry = map._entries[lastIndex];
            map._entries[toDeleteIndex] = lastEntry;
            map._indexes[lastEntry.key] = toDeleteIndex + 1;
        }
        map._entries.pop();
        delete map._indexes[bkey];
        return true;
    }

    function contains(
        UintToBytes32Map storage map,
        uint64 key
    ) internal view returns (bool) {
        return map._indexes[bytes32(uint256(key))] != 0;
    }

    function length(
        UintToBytes32Map storage map
    ) internal view returns (uint64) {
        return uint64(map._entries.length);
    }

    function at(
        UintToBytes32Map storage map,
        uint64 index
    ) internal view returns (uint64, bytes32) {
        require(index < uint64(map._entries.length));
        Entry storage entry = map._entries[index];
        return (uint64(uint256(entry.key)), entry.value);
    }
}