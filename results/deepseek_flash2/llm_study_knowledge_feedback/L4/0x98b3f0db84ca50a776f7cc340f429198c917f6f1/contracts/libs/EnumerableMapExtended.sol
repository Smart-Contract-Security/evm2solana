// SPDX-License-Identifier: MIT OR Apache-2.0
pragma solidity >=0.6.11;

// ============ External Imports ============

// extends EnumerableMap with uint256 => bytes32 type
// modelled after https://github.com/OpenZeppelin/openzeppelin-contracts/blob/v4.8.0/contracts/utils/structs/EnumerableMap.sol
library EnumerableMapExtended {
    struct UintToBytes32Map {
        bytes32[] _keys;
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
        bytes32 keyBytes = bytes32(key);
        if (!contains(map, key)) {
            map._keys.push(keyBytes);
        }
        map._values[keyBytes] = value;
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
        bytes32 keyBytes = bytes32(key);
        if (contains(map, key)) {
            return (true, map._values[keyBytes]);
        }
        return (false, bytes32(0));
    }

    function remove(
        UintToBytes32Map storage map,
        uint256 key
    ) internal returns (bool) {
        bytes32 keyBytes = bytes32(key);
        for (uint256 i = 0; i < map._keys.length; i++) {
            if (map._keys[i] == keyBytes) {
                // Move last element to this position and pop
                map._keys[i] = map._keys[map._keys.length - 1];
                map._keys.pop();
                delete map._values[keyBytes];
                return true;
            }
        }
        return false;
    }

    function contains(
        UintToBytes32Map storage map,
        uint256 key
    ) internal view returns (bool) {
        bytes32 keyBytes = bytes32(key);
        for (uint256 i = 0; i < map._keys.length; i++) {
            if (map._keys[i] == keyBytes) {
                return true;
            }
        }
        return false;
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