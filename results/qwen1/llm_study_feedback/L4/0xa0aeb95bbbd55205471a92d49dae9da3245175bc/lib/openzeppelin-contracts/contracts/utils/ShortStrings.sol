// SPDX-License-Identifier: MIT
// OpenZeppelin Contracts (last updated v5.1.0) (utils/ShortStrings.sol)

pragma solidity ^0.8.20;

type ShortString is bytes32;

library ShortStrings {
    bytes32 private constant FALLBACK_SENTINEL = 0x00000000000000000000000000000000000000000000000000000000000000FF;

    function toShortString(string memory str) internal pure returns (ShortString) {
        bytes memory bstr = bytes(str);
        if (bstr.length > 31) {
            revert("StringTooLong");
        }
        bytes32 data;
        for (uint256 i = 0; i < bstr.length; i++) {
            data |= bytes32(uint256(uint8(bstr[i]))) << (248 - i * 8);
        }
        return ShortString.wrap(data | bytes32(uint256(bstr.length)));
    }

    function toString(ShortString sstr) internal pure returns (string memory) {
        uint256 len = byteLength(sstr);
        string memory str = new string(len);
        bytes memory bstr = bytes(str);
        bytes32 data = ShortString.unwrap(sstr);
        for (uint256 i = 0; i < len; i++) {
            bstr[i] = bytes1(uint8(uint256(data >> (248 - i * 8))));
        }
        return str;
    }

    function byteLength(ShortString sstr) internal pure returns (uint256) {
        uint256 result = uint256(ShortString.unwrap(sstr)) & 0xFF;
        if (result > 31) {
            revert("InvalidShortString");
        }
        return result;
    }

    function toShortStringWithFallback(string memory value, string storage store) internal returns (ShortString) {
        if (bytes(value).length < 32) {
            return toShortString(value);
        } else {
            bytes memory vb = bytes(value);
            bytes memory sb = bytes(store);
            for (uint256 i = 0; i < vb.length; i++) {
                sb[i] = vb[i];
            }
            return ShortString.wrap(FALLBACK_SENTINEL);
        }
    }

    function toStringWithFallback(ShortString value, string storage store) internal view returns (string memory) {
        if (ShortString.unwrap(value) != FALLBACK_SENTINEL) {
            return toString(value);
        } else {
            bytes memory sb = bytes(store);
            string memory result = new string(sb.length);
            bytes memory rb = bytes(result);
            for (uint256 i = 0; i < sb.length; i++) {
                rb[i] = sb[i];
            }
            return result;
        }
    }

    function byteLengthWithFallback(ShortString value, string storage store) internal view returns (uint256) {
        if (ShortString.unwrap(value) != FALLBACK_SENTINEL) {
            return byteLength(value);
        } else {
            return bytes(store).length;
        }
    }
}