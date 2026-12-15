// SPDX-License-Identifier: MIT OR Apache-2.0
pragma solidity >=0.6.11;

// ============ External Imports ============

// extends EnumerableMap with uint256 => bytes32 type
// modelled after https://github.com/OpenZeppelin/openzeppelin-contracts/blob/v4.8.0/contracts/utils/structs/EnumerableMap.sol
library EnumerableMapExtended {
    struct UintToBytes32Map {
        bytes32[] _keys;
        mapping(bytes32 => uint256) _keyIndexes;
        mapping(bytes32 => bytes32) _values;
    }

    // ============ Library Functions ============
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
        bytes32 _key = bytes32(key);
        if (!contains(map, key)) {
            map._keys.push(_key);
            map._keyIndexes[_key] = map._keys.length;
        }
        map._values[_key] = value;
    }

    function get(
        UintToBytes32Map storage map,
        uint256 key
    ) internal view returns (bytes32) {
        return map._values[bytes32(key)];
    }

    function tryGet(
        UintToBytes32Map storage map,
        uint256 key
    ) internal view returns (bool, bytes32) {
        bytes32 _key = bytes32(key);
        if (contains(map, key)) {
            return (true, map._values[_key]);
        }
        return (false, bytes32(0));
    }

    function remove(
        UintToBytes32Map storage map,
        uint256 key
    ) internal returns (bool) {
        bytes32 _key = bytes32(key);
        uint256 index = map._keyIndexes[_key];
        if (index == 0) {
            return false;
        }
        uint256 lastIndex = map._keys.length - 1;
        if (index - 1 != lastIndex) {
            bytes32 lastKey = map._keys[lastIndex];
            map._keys[index - 1] = lastKey;
            map._keyIndexes[lastKey] = index;
        }
        map._keys.pop();
        delete map._keyIndexes[_key];
        delete map._values[_key];
        return true;
    }

    function contains(
        UintToBytes32Map storage map,
        uint256 key
    ) internal view returns (bool) {
        return map._keyIndexes[bytes32(key)] != 0;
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
        bytes32 key = map._keys[index];
        return (uint256(key), map._values[key]);
    }
}