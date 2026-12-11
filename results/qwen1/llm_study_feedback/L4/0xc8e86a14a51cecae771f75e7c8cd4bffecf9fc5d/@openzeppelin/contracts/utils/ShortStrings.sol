// SPDX-License-Identifier: MIT
// OpenZeppelin Contracts (last updated v4.9.0) (utils/ShortStrings.sol)

pragma solidity ^0.8.8;

type ShortString is bytes32;

library ShortStrings {
    // Used as an identifier for strings longer than 31 bytes.
    bytes32 private constant _FALLBACK_SENTINEL = 0x00000000000000000000000000000000000000000000000000000000000000FF;

    /**
     * @dev Encode a string of at most 31 chars into a `ShortString`.
     *
     * This will trigger a revert if the input string is too long.
     */
    function toShortString(string memory str) internal pure returns (ShortString) {
        bytes memory bstr = bytes(str);
        require(bstr.length <= 31, "StringTooLong");
        bytes32 result;
        for (uint256 i = 0; i < bstr.length; i++) {
            result |= bytes32(uint256(uint8(bstr[i]))) << (8 * (31 - i));
        }
        return ShortString.wrap(result | bytes32(uint256(bstr.length)));
    }

    /**
     * @dev Decode a `ShortString` back to a "normal" string.
     */
    function toString(ShortString sstr) internal pure returns (string memory) {
        uint256 len = byteLength(sstr);
        bytes memory bstr = new bytes(len);
        bytes32 unwrapped = ShortString.unwrap(sstr);
        for (uint256 i = 0; i < len; i++) {
            bstr[i] = unwrapped[i];
        }
        return string(bstr);
    }

    /**
     * @dev Return the length of a `ShortString`.
     */
    function byteLength(ShortString sstr) internal pure returns (uint256) {
        uint256 result = uint256(ShortString.unwrap(sstr)) & 0xFF;
        require(result <= 31, "InvalidShortString");
        return result;
    }

    /**
     * @dev Encode a string into a `ShortString`, or write it to storage if it is too long.
     */
    function toShortStringWithFallback(string memory value, string storage store) internal returns (ShortString) {
        if (bytes(value).length < 32) {
            return toShortString(value);
        } else {
            bytes memory vb = bytes(value);
            bytes storage sb = bytes(store);
            delete sb;
            for (uint256 i = 0; i < vb.length; i++) {
                sb.push(vb[i]);
            }
            return ShortString.wrap(_FALLBACK_SENTINEL);
        }
    }

    /**
     * @dev Decode a string that was encoded to `ShortString` or written to storage using {setWithFallback}.
     */
    function toStringWithFallback(ShortString value, string storage store) internal view returns (string memory) {
        if (ShortString.unwrap(value) != _FALLBACK_SENTINEL) {
            return toString(value);
        } else {
            bytes memory result = new bytes(bytes(store).length);
            for (uint256 i = 0; i < bytes(store).length; i++) {
                result[i] = bytes(store)[i];
            }
            return string(result);
        }
    }

    /**
     * @dev Return the length of a string that was encoded to `ShortString` or written to storage using {setWithFallback}.
     *
     * WARNING: This will return the "byte length" of the string. This may not reflect the actual length in terms of
     * actual characters as the UTF-8 encoding of a single character can span over multiple bytes.
     */
    function byteLengthWithFallback(ShortString value, string storage store) internal view returns (uint256) {
        if (ShortString.unwrap(value) != _FALLBACK_SENTINEL) {
            return byteLength(value);
        } else {
            return bytes(store).length;
        }
    }
}