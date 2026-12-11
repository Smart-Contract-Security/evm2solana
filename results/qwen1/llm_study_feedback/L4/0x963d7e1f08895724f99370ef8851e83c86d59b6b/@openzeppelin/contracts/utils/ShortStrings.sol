// SPDX-License-Identifier: MIT
// OpenZeppelin Contracts (last updated v5.5.0) (utils/ShortStrings.sol)

pragma solidity ^0.8.20;

type ShortString is bytes32;

library ShortStrings {
    bytes32 private constant FALLBACK_SENTINEL = 0x00000000000000000000000000000000000000000000000000000000000000FF;

    function toShortString(string memory str) internal pure returns (ShortString) {
        bytes memory bstr = bytes(str);
        if (bstr.length > 0x1f) {
            revert("StringTooLong");
        }
        bytes32 result;
        for (uint256 i = 0; i < bstr.length; i++) {
            result |= bytes32(uint256(uint8(bstr[i]))) << (248 - i * 8);
        }
        result |= bytes32(uint256(bstr.length));
        return ShortString.wrap(result);
    }

    function toString(ShortString sstr) internal pure returns (string memory) {
        uint256 len = byteLength(sstr);
        bytes32 unwrapped = ShortString.unwrap(sstr);
        bytes memory bstr = new bytes(len);
        for (uint256 i = 0; i < len; i++) {
            bstr[i] = unwrapped[i];
        }
        return string(bstr);
    }

    function byteLength(ShortString sstr) internal pure returns (uint256) {
        uint256 result = uint256(ShortString.unwrap(sstr)) & 0xFF;
        if (result > 0x1f) {
            revert("InvalidShortString");
        }
        return result;
    }

    function toShortStringWithFallback(string memory value, string storage store) internal returns (ShortString) {
        if (bytes(value).length < 0x20) {
            return toShortString(value);
        } else {
            bytes memory vb = bytes(value);
            bytes storage sb = bytes(store);
            delete sb;
            for (uint256 i = 0; i < vb.length; i++) {
                sb.push(vb[i]);
            }
            return ShortString.wrap(FALLBACK_SENTINEL);
        }
    }

    function toStringWithFallback(ShortString value, string storage store) internal view returns (string memory) {
        if (ShortString.unwrap(value) != FALLBACK_SENTINEL) {
            return toString(value);
        } else {
            bytes memory sb = bytes(store);
            bytes memory result = new bytes(sb.length);
            for (uint256 i = 0; i < sb.length; i++) {
                result[i] = sb[i];
            }
            return string(result);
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