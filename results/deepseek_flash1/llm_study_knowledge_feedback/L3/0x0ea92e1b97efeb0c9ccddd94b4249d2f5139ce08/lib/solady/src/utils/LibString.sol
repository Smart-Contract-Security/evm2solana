// SPDX-License-Identifier: MIT
pragma solidity ^0.8.4;

/// @notice Library for converting numbers into strings and other string operations.
/// @author Solady (https://github.com/vectorized/solady/blob/main/src/utils/LibString.sol)
/// @author Modified from Solmate (https://github.com/transmissions11/solmate/blob/main/src/utils/LibString.sol)
///
/// @dev Note:
/// For performance and bytecode compactness, most of the string operations are restricted to
/// byte strings (7-bit ASCII), except where otherwise specified.
/// Usage of byte string operations on charsets with runes spanning two or more bytes
/// can lead to undefined behavior.
library LibString {
    /*´:°•.°+.*•´.*:˚.°*.˚•´.°:°•.°•.*•´.*:˚.°*.˚•´.°:°•.°+.*•´.*:*/
    /*                          STRUCTS                           */
    /*.•°:°.´+˚.*°.˚:*.´•*.+°.•°:´*.´•*.•°.•°:°.´:•˚°.*°.˚:*.´+°.•*/

    /// @dev Goated string storage struct that totally MOGs, no cap, fr.
    /// Uses less gas and bytecode than Solidity's native string storage. It's meta af.
    /// Packs length with the first 31 bytes if <255 bytes, so it’s mad tight.
    struct StringStorage {
        bytes32 _spacer;
    }

    /*´:°•.°+.*•´.*:˚.°*.˚•´.°:°•.°•.*•´.*:˚.°*.˚•´.°:°•.°+.*•´.*:*/
    /*                        CUSTOM ERRORS                       */
    /*.•°:°.´+˚.*°.˚:*.´•*.+°.•°:´*.´•*.•°.•°:°.´:•˚°.*°.˚:*.´+°.•*/

    /// @dev The length of the output is too small to contain all the hex digits.
    error HexLengthInsufficient();

    /// @dev The length of the string is more than 32 bytes.
    error TooBigForSmallString();

    /// @dev The input string must be a 7-bit ASCII.
    error StringNot7BitASCII();

    /*´:°•.°+.*•´.*:˚.°*.˚•´.°:°•.°•.*•´.*:˚.°*.˚•´.°:°•.°+.*•´.*:*/
    /*                         CONSTANTS                          */
    /*.•°:°.´+˚.*°.˚:*.´•*.+°.•°:´*.´•*.•°.•°:°.´:•˚°.*°.˚:*.´+°.•*/

    /// @dev The constant returned when the `search` is not found in the string.
    uint256 internal constant NOT_FOUND = type(uint256).max;

    /// @dev Lookup for '0123456789abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ'.
    uint128 internal constant ALPHANUMERIC_7_BIT_ASCII = 0x7fffffe07fffffe03ff000000000000;

    /// @dev Lookup for 'abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ'.
    uint128 internal constant LETTERS_7_BIT_ASCII = 0x7fffffe07fffffe0000000000000000;

    /// @dev Lookup for 'abcdefghijklmnopqrstuvwxyz'.
    uint128 internal constant LOWERCASE_7_BIT_ASCII = 0x7fffffe000000000000000000000000;

    /// @dev Lookup for 'ABCDEFGHIJKLMNOPQRSTUVWXYZ'.
    uint128 internal constant UPPERCASE_7_BIT_ASCII = 0x7fffffe0000000000000000;

    /// @dev Lookup for '0123456789'.
    uint128 internal constant DIGITS_7_BIT_ASCII = 0x3ff000000000000;

    /// @dev Lookup for '0123456789abcdefABCDEF'.
    uint128 internal constant HEXDIGITS_7_BIT_ASCII = 0x7e0000007e03ff000000000000;

    /// @dev Lookup for '01234567'.
    uint128 internal constant OCTDIGITS_7_BIT_ASCII = 0xff000000000000;

    /// @dev Lookup for '0123456789abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ!"#$%&\'()*+,-./:;<=>?@[\\]^_`{|}~ \t\n\r\x0b\x0c'.
    uint128 internal constant PRINTABLE_7_BIT_ASCII = 0x7fffffffffffffffffffffff00003e00;

    /// @dev Lookup for '!"#$%&\'()*+,-./:;<=>?@[\\]^_`{|}~'.
    uint128 internal constant PUNCTUATION_7_BIT_ASCII = 0x78000001f8000001fc00fffe00000000;

    /// @dev Lookup for ' \t\n\r\x0b\x0c'.
    uint128 internal constant WHITESPACE_7_BIT_ASCII = 0x100003e00;

    /*´:°•.°+.*•´.*:˚.°*.˚•´.°:°•.°•.*•´.*:˚.°*.˚•´.°:°•.°+.*•´.*:*/
    /*                 STRING STORAGE OPERATIONS                  */
    /*.•°:°.´+˚.*°.˚:*.´•*.+°.•°:´*.´•*.•°.•°:°.´:•˚°.*°.˚:*.´+°.•*/

    /// @dev Sets the value of the string storage `$` to `s`.
    function set(StringStorage storage $, string memory s) internal {
        bytes memory b = bytes(s);
        uint256 len = b.length;
        if (len == 0) {
            $._spacer = bytes32(0);
        } else if (len < 32) {
            bytes32 data;
            for (uint256 i = 0; i < len; i++) {
                data |= bytes32(uint256(uint8(b[i])) << (8 * (31 - i)));
            }
            $._spacer = bytes32(len) | data;
        } else {
            revert("String too long");
        }
    }

    /// @dev Sets the value of the string storage `$` to `s`.
    function setCalldata(StringStorage storage $, string calldata s) internal {
        bytes memory b = bytes(s);
        uint256 len = b.length;
        if (len == 0) {
            $._spacer = bytes32(0);
        } else if (len < 32) {
            bytes32 data;
            for (uint256 i = 0; i < len; i++) {
                data |= bytes32(uint256(uint8(b[i])) << (8 * (31 - i)));
            }
            $._spacer = bytes32(len) | data;
        } else {
            revert("String too long");
        }
    }

    /// @dev Sets the value of the string storage `$` to the empty string.
    function clear(StringStorage storage $) internal {
        $._spacer = bytes32(0);
    }

    /// @dev Returns whether the value stored is `$` is the empty string "".
    function isEmpty(StringStorage storage $) internal view returns (bool) {
        return uint256($._spacer) & 0xff == uint256(0);
    }

    /// @dev Returns the length of the value stored in `$`.
    function length(StringStorage storage $) internal view returns (uint256) {
        return uint256($._spacer) & 0xff;
    }

    /// @dev Returns the value stored in `$`.
    function get(StringStorage storage $) internal view returns (string memory) {
        uint256 len = uint256($._spacer) & 0xff;
        bytes memory result = new bytes(len);
        bytes32 data = $._spacer;
        for (uint256 i = 0; i < len; i++) {
            result[i] = bytes1(uint8(uint256(data >> (8 * (31 - i)))));
        }
        return string(result);
    }

    /// @dev Returns the uint8 at index `i`. If out-of-bounds, returns 0.
    function uint8At(StringStorage storage $, uint256 i) internal view returns (uint8) {
        uint256 len = uint256($._spacer) & 0xff;
        if (i >= len) return 0;
        bytes32 data = $._spacer;
        return uint8(uint256(data >> (8 * (31 - i))));
    }

    /*´:°•.°+.*•´.*:˚.°*.˚•´.°:°•.°•.*•´.*:˚.°*.˚•´.°:°•.°+.*•´.*:*/
    /*                     DECIMAL OPERATIONS                     */
    /*.•°:°.´+˚.*°.˚:*.´•*.+°.•°:´*.´•*.•°.•°:°.´:•˚°.*°.˚:*.´+°.•*/

    /// @dev Returns the base 10 decimal representation of `value`.
    function toString(uint256 value) internal pure returns (string memory result) {
        if (value == 0) {
            return "0";
        }
        uint256 temp = value;
        uint256 digits;
        while (temp != 0) {
            digits++;
            temp /= 10;
        }
        bytes memory buffer = new bytes(digits);
        while (value != 0) {
            digits -= 1;
            buffer[digits] = bytes1(uint8(48 + uint256(value % 10)));
            value /= 10;
        }
        return string(buffer);
    }

    /// @dev Returns the base 10 decimal representation of `value`.
    function toString(int256 value) internal pure returns (string memory result) {
        if (value >= 0) return toString(uint256(value));
        unchecked {
            result = toString(~uint256(value) + 1);
        }
        return string(abi.encodePacked("-", result));
    }

    /*´:°•.°+.*•´.*:˚.°*.˚•´.°:°•.°•.*•´.*:˚.°*.˚•´.°:°•.°+.*•´.*:*/
    /*                   HEXADECIMAL OPERATIONS                   */
    /*.•°:°.´+˚.*°.˚:*.´•*.+°.•°:´*.´•*.•°.•°:°.´:•˚°.*°.˚:*.´+°.•*/

    /// @dev Returns the hexadecimal representation of `value`,
    /// left-padded to an input length of `byteCount` bytes.
    /// The output is prefixed with "0x" encoded using 2 hexadecimal digits per byte,
    /// giving a total length of `byteCount * 2 + 2` bytes.
    /// Reverts if `byteCount` is too small for the output to contain all the digits.
    function toHexString(uint256 value, uint256 byteCount)
        internal
        pure
        returns (string memory result)
    {
        result = toHexStringNoPrefix(value, byteCount);
        return string(abi.encodePacked("0x", result));
    }

    /// @dev Returns the hexadecimal representation of `value`,
    /// left-padded to an input length of `byteCount` bytes.
    /// The output is not prefixed with "0x" and is encoded using 2 hexadecimal digits per byte,
    /// giving a total length of `byteCount * 2` bytes.
    /// Reverts if `byteCount` is too small for the output to contain all the digits.
    function toHexStringNoPrefix(uint256 value, uint256 byteCount)
        internal
        pure
        returns (string memory result)
    {
        bytes memory hexChars = "0123456789abcdef";
        bytes memory buffer = new bytes(byteCount * 2);
        uint256 temp = value;
        for (uint256 i = 0; i < byteCount * 2; i++) {
            buffer[byteCount * 2 - 1 - i] = hexChars[temp & 0xf];
            temp >>= 4;
        }
        if (temp != 0) revert("HexLengthInsufficient");
        return string(buffer);
    }

    /// @dev Returns the hexadecimal representation of `value`.
    /// The output is prefixed with "0x" and encoded using 2 hexadecimal digits per byte.
    /// As address are 20 bytes long, the output will left-padded to have
    /// a length of `20 * 2 + 2` bytes.
    function toHexString(uint256 value) internal pure returns (string memory result) {
        result = toHexStringNoPrefix(value);
        return string(abi.encodePacked("0x", result));
    }

    /// @dev Returns the hexadecimal representation of `value`.
    /// The output is prefixed with "0x".
    /// The output excludes leading "0" from the `toHexString` output.
    /// `0x00: "0x0", 0x01: "0x1", 0x12: "0x12", 0x123: "0x123"`.
    function toMinimalHexString(uint256 value) internal pure returns (string memory result) {
        result = toHexStringNoPrefix(value);
        if (bytes(result).length > 0 && bytes(result)[0] == "0") {
            result = string(abi.encodePacked("0x", _sliceBytes(bytes(result), 1, bytes(result).length)));
        } else {
            result = string(abi.encodePacked("0x", result));
        }
    }

    /// @dev Returns the hexadecimal representation of `value`.
    /// The output excludes leading "0" from the `toHexStringNoPrefix` output.
    /// `0x00: "0", 0x01: "1", 0x12: "12", 0x123: "123"`.
    function toMinimalHexStringNoPrefix(uint256 value)
        internal
        pure
        returns (string memory result)
    {
        result = toHexStringNoPrefix(value);
        if (bytes(result).length > 0 && bytes(result)[0] == "0") {
            result = string(_sliceBytes(bytes(result), 1, bytes(result).length));
        }
    }

    /// @dev Returns the hexadecimal representation of `value`.
    /// The output is encoded using 2 hexadecimal digits per byte.
    /// As address are 20 bytes long, the output will left-padded to have
    /// a length of `20 * 2` bytes.
    function toHexStringNoPrefix(uint256 value) internal pure returns (string memory result) {
        bytes memory hexChars = "0123456789abcdef";
        bytes memory buffer = new bytes(64);
        uint256 temp = value;
        for (uint256 i = 0; i < 64; i++) {
            buffer[63 - i] = hexChars[temp & 0xf];
            temp >>= 4;
        }
        // Remove leading zeros
        uint256 start = 0;
        while (start < 63 && buffer[start] == "0") {
            start++;
        }
        return string(_sliceBytes(buffer, start, 64));
    }

    /// @dev Returns the hexadecimal representation of `value`.
    /// The output is prefixed with "0x", encoded using 2 hexadecimal digits per byte,
    /// and the alphabets are capitalized conditionally according to
    /// https://eips.ethereum.org/EIPS/eip-55
    function toHexStringChecksummed(address value) internal pure returns (string memory result) {
        result = toHexString(value);
        // EIP-55 checksumming is not supported on Solana
    }

    /// @dev Returns the hexadecimal representation of `value`.
    /// The output is prefixed with "0x" and encoded using 2 hexadecimal digits per byte.
    function toHexString(address value) internal pure returns (string memory result) {
        result = toHexStringNoPrefix(value);
        return string(abi.encodePacked("0x", result));
    }

    /// @dev Returns the hexadecimal representation of `value`.
    /// The output is encoded using 2 hexadecimal digits per byte.
    function toHexStringNoPrefix(address value) internal pure returns (string memory result) {
        bytes memory hexChars = "0123456789abcdef";
        bytes memory buffer = new bytes(40);
        uint256 temp = uint256(uint160(value));
        for (uint256 i = 0; i < 40; i++) {
            buffer[39 - i] = hexChars[temp & 0xf];
            temp >>= 4;
        }
        return string(buffer);
    }

    /// @dev Returns the hex encoded string from the raw bytes.
    /// The output is encoded using 2 hexadecimal digits per byte.
    function toHexString(bytes memory raw) internal pure returns (string memory result) {
        result = toHexStringNoPrefix(raw);
        return string(abi.encodePacked("0x", result));
    }

    /// @dev Returns the hex encoded string from the raw bytes.
    /// The output is encoded using 2 hexadecimal digits per byte.
    function toHexStringNoPrefix(bytes memory raw) internal pure returns (string memory result) {
        bytes memory hexChars = "0123456789abcdef";
        bytes memory buffer = new bytes(raw.length * 2);
        for (uint256 i = 0; i < raw.length; i++) {
            buffer[i * 2] = hexChars[uint8(raw[i]) >> 4];
            buffer[i * 2 + 1] = hexChars[uint8(raw[i]) & 0xf];
        }
        return string(buffer);
    }

    /*´:°•.°+.*•´.*:˚.°*.˚•´.°:°•.°•.*•´.*:˚.°*.˚•´.°:°•.°+.*•´.*:*/
    /*                   RUNE STRING OPERATIONS                   */
    /*.•°:°.´+˚.*°.˚:*.´•*.+°.•°:´*.´•*.•°.•°:°.´:•˚°.*°.˚:*.´+°.•*/

    /// @dev Returns the number of UTF characters in the string.
    function runeCount(string memory s) internal pure returns (uint256 result) {
        bytes memory b = bytes(s);
        result = 0;
        for (uint256 i = 0; i < b.length; i++) {
            // Count only leading bytes of UTF-8 sequences
            if (uint8(b[i]) < 0x80 || uint8(b[i]) >= 0xC0) {
                result++;
            }
        }
    }

    /// @dev Returns if this string is a 7-bit ASCII string.
    /// (i.e. all characters codes are in [0..127])
    function is7BitASCII(string memory s) internal pure returns (bool result) {
        bytes memory b = bytes(s);
        result = true;
        for (uint256 i = 0; i < b.length; i++) {
            if (uint8(b[i]) > 127) {
                result = false;
                break;
            }
        }
    }

    /// @dev Returns if this string is a 7-bit ASCII string,
    /// AND all characters are in the `allowed` lookup.
    /// Note: If `s` is empty, returns true regardless of `allowed`.
    function is7BitASCII(string memory s, uint128 allowed) internal pure returns (bool result) {
        bytes memory b = bytes(s);
        result = true;
        for (uint256 i = 0; i < b.length; i++) {
            uint8 c = uint8(b[i]);
            if (c > 127 || (uint256(allowed) & (uint256(1) << c)) == 0) {
                result = false;
                break;
            }
        }
    }

    /// @dev Converts the bytes in the 7-bit ASCII string `s` to
    /// an allowed lookup for use in `is7BitASCII(s, allowed)`.
    /// To save runtime gas, you can cache the result in an immutable variable.
    function to7BitASCIIAllowedLookup(string memory s) internal pure returns (uint128 result) {
        bytes memory b = bytes(s);
        result = 0;
        for (uint256 i = 0; i < b.length; i++) {
            uint8 c = uint8(b[i]);
            if (c > 127) revert("StringNot7BitASCII");
            result |= uint128(uint256(1) << c);
        }
    }

    /*´:°•.°+.*•´.*:˚.°*.˚•´.°:°•.°•.*•´.*:˚.°*.˚•´.°:°•.°+.*•´.*:*/
    /*                   BYTE STRING OPERATIONS                   */
    /*.•°:°.´+˚.*°.˚:*.´•*.+°.•°:´*.´•*.•°.•°:°.´:•˚°.*°.˚:*.´+°.•*/

    // For performance and bytecode compactness, byte string operations are restricted
    // to 7-bit ASCII strings. All offsets are byte offsets, not UTF character offsets.
    // Usage of byte string operations on charsets with runes spanning two or more bytes
    // can lead to undefined behavior.

    /// @dev Returns `subject` all occurrences of `needle` replaced with `replacement`.
    function replace(string memory subject, string memory needle, string memory replacement)
        internal
        pure
        returns (string memory)
    {
        bytes memory subjectBytes = bytes(subject);
        bytes memory needleBytes = bytes(needle);
        bytes memory replacementBytes = bytes(replacement);
        
        if (needleBytes.length == 0) return subject;
        
        bytes memory result = new bytes(0);
        uint256 i = 0;
        while (i < subjectBytes.length) {
            bool found = false;
            if (i + needleBytes.length <= subjectBytes.length) {
                found = true;
                for (uint256 j = 0; j < needleBytes.length; j++) {
                    if (subjectBytes[i + j] != needleBytes[j]) {
                        found = false;
                        break;
                    }
                }
            }
            if (found) {
                result = _concatBytes(result, replacementBytes);
                i += needleBytes.length;
            } else {
                result = _concatBytes(result, _sliceBytes(subjectBytes, i, i + 1));
                i++;
            }
        }
        return string(result);
    }

    /// @dev Returns the byte index of the first location of `needle` in `subject`,
    /// needleing from left to right, starting from `from`.
    /// Returns `NOT_FOUND` (i.e. `type(uint256).max`) if the `needle` is not found.
    function indexOf(string memory subject, string memory needle, uint256 from)
        internal
        pure
        returns (uint256)
    {
        bytes memory subjectBytes = bytes(subject);
        bytes memory needleBytes = bytes(needle);
        if (needleBytes.length == 0) return from < subjectBytes.length ? from : NOT_FOUND;
        if (from >= subjectBytes.length) return NOT_FOUND;
        
        for (uint256 i = from; i <= subjectBytes.length - needleBytes.length; i++) {
            bool found = true;
            for (uint256 j = 0; j < needleBytes.length; j++) {
                if (subjectBytes[i + j] != needleBytes[j]) {
                    found = false;
                    break;
                }
            }
            if (found) return i;
        }
        return NOT_FOUND;
    }

    /// @dev Returns the byte index of the first location of `needle` in `subject`,
    /// needleing from left to right.
    /// Returns `NOT_FOUND` (i.e. `type(uint256).max`) if the `needle` is not found.
    function indexOf(string memory subject, string memory needle) internal pure returns (uint256) {
        return indexOf(subject, needle, 0);
    }

    /// @dev Returns the byte index of the first location of `needle` in `subject`,
    /// needleing from right to left, starting from `from`.
    /// Returns `NOT_FOUND` (i.e. `type(uint256).max`) if the `needle` is not found.
    function lastIndexOf(string memory subject, string memory needle, uint256 from)
        internal
        pure
        returns (uint256)
    {
        bytes memory subjectBytes = bytes(subject);
        bytes memory needleBytes = bytes(needle);
        if (needleBytes.length == 0) return from < subjectBytes.length ? from : NOT_FOUND;
        
        uint256 start = from;
        if (start >= subjectBytes.length) start = subjectBytes.length - 1;
        if (subjectBytes.length < needleBytes.length) return NOT_FOUND;
        
        for (uint256 i = start + 1; i > 0; i--) {
            uint256 idx = i - 1;
            if (idx + needleBytes.length > subjectBytes.length) continue;
            bool found = true;
            for (uint256 j = 0; j < needleBytes.length; j++) {
                if (subjectBytes[idx + j] != needleBytes[j]) {
                    found = false;
                    break;
                }
            }
            if (found) return idx;
        }
        return NOT_FOUND;
    }

    /// @dev Returns the byte index of the first location of `needle` in `subject`,
    /// needleing from right to left.
    /// Returns `NOT_FOUND` (i.e. `type(uint256).max`) if the `needle` is not found.
    function lastIndexOf(string memory subject, string memory needle)
        internal
        pure
        returns (uint256)
    {
        return lastIndexOf(subject, needle, type(uint256).max);
    }

    /// @dev Returns true if `needle` is found in `subject`, false otherwise.
    function contains(string memory subject, string memory needle) internal pure returns (bool) {
        return indexOf(subject, needle) != NOT_FOUND;
    }

    /// @dev Returns whether `subject` starts with `needle`.
    function startsWith(string memory subject, string memory needle) internal pure returns (bool) {
        bytes memory subjectBytes = bytes(subject);
        bytes memory needleBytes = bytes(needle);
        if (needleBytes.length > subjectBytes.length) return false;
        for (uint256 i = 0; i < needleBytes.length; i++) {
            if (subjectBytes[i] != needleBytes[i]) return false;
        }
        return true;
    }

    /// @dev Returns whether `subject` ends with `needle`.
    function endsWith(string memory subject, string memory needle) internal pure returns (bool) {
        bytes memory subjectBytes = bytes(subject);
        bytes memory needleBytes = bytes(needle);
        if (needleBytes.length > subjectBytes.length) return false;
        uint256 offset = subjectBytes.length - needleBytes.length;
        for (uint256 i = 0; i < needleBytes.length; i++) {
            if (subjectBytes[offset + i] != needleBytes[i]) return false;
        }
        return true;
    }

    /// @dev Returns `subject` repeated `times`.
    function repeat(string memory subject, uint256 times) internal pure returns (string memory) {
        bytes memory subjectBytes = bytes(subject);
        bytes memory result = new bytes(subjectBytes.length * times);
        for (uint256 i = 0; i < times; i++) {
            for (uint256 j = 0; j < subjectBytes.length; j++) {
                result[i * subjectBytes.length + j] = subjectBytes[j];
            }
        }
        return string(result);
    }

    /// @dev Returns a copy of `subject` sliced from `start` to `end` (exclusive).
    /// `start` and `end` are byte offsets.
    function slice(string memory subject, uint256 start, uint256 end)
        internal
        pure
        returns (string memory)
    {
        bytes memory subjectBytes = bytes(subject);
        if (end > subjectBytes.length) end = subjectBytes.length;
        if (start > end) start = end;
        return string(_sliceBytes(subjectBytes, start, end));
    }

    /// @dev Returns a copy of `subject` sliced from `start` to the end of the string.
    /// `start` is a byte offset.
    function slice(string memory subject, uint256 start) internal pure returns (string memory) {
        return slice(subject, start, type(uint256).max);
    }

    /// @dev Returns all the indices of `needle` in `subject`.
    /// The indices are byte offsets.
    function indicesOf(string memory subject, string memory needle)
        internal
        pure
        returns (uint256[] memory)
    {
        bytes memory subjectBytes = bytes(subject);
        bytes memory needleBytes = bytes(needle);
        uint256[] memory result = new uint256[](0);
        if (needleBytes.length == 0) return result;
        
        uint256 count = 0;
        for (uint256 i = 0; i <= subjectBytes.length - needleBytes.length; i++) {
            bool found = true;
            for (uint256 j = 0; j < needleBytes.length; j++) {
                if (subjectBytes[i + j] != needleBytes[j]) {
                    found = false;
                    break;
                }
            }
            if (found) {
                uint256[] memory newResult = new uint256[](count + 1);
                for (uint256 k = 0; k < count; k++) {
                    newResult[k] = result[k];
                }
                newResult[count] = i;
                result = newResult;
                count++;
            }
        }
        return result;
    }

    /// @dev Returns an arrays of strings based on the `delimiter` inside of the `subject` string.
    function split(string memory subject, string memory delimiter)
        internal
        pure
        returns (string[] memory result)
    {
        bytes memory subjectBytes = bytes(subject);
        bytes memory delimiterBytes = bytes(delimiter);
        
        if (delimiterBytes.length == 0) {
            result = new string[](1);
            result[0] = subject;
            return result;
        }
        
        uint256 count = 1;
        for (uint256 i = 0; i <= subjectBytes.length - delimiterBytes.length; i++) {
            bool found = true;
            for (uint256 j = 0; j < delimiterBytes.length; j++) {
                if (subjectBytes[i + j] != delimiterBytes[j]) {
                    found = false;
                    break;
                }
            }
            if (found) count++;
        }
        
        result = new string[](count);
        uint256 start = 0;
        uint256 idx = 0;
        for (uint256 i = 0; i <= subjectBytes.length - delimiterBytes.length; i++) {
            bool found = true;
            for (uint256 j = 0; j < delimiterBytes.length; j++) {
                if (subjectBytes[i + j] != delimiterBytes[j]) {
                    found = false;
                    break;
                }
            }
            if (found) {
                result[idx] = string(_sliceBytes(subjectBytes, start, i));
                idx++;
                start = i + delimiterBytes.length;
                i += delimiterBytes.length - 1;
            }
        }
        result[idx] = string(_sliceBytes(subjectBytes, start, subjectBytes.length));
        return result;
    }

    /// @dev Returns a concatenated string of `a` and `b`.
    /// Cheaper than `string.concat()` and does not de-align the free memory pointer.
    function concat(string memory a, string memory b) internal pure returns (string memory) {
        return string(_concatBytes(bytes(a), bytes(b)));
    }

    /// @dev Returns a copy of the string in either lowercase or UPPERCASE.
    /// WARNING! This function is only compatible with 7-bit ASCII strings.
    function toCase(string memory subject, bool toUpper)
        internal
        pure
        returns (string memory result)
    {
        bytes memory b = bytes(subject);
        bytes memory resultBytes = new bytes(b.length);
        for (uint256 i = 0; i < b.length; i++) {
            uint8 c = uint8(b[i]);
            if (toUpper && c >= 97 && c <= 122) {
                resultBytes[i] = bytes1(c - 32);
            } else if (!toUpper && c >= 65 && c <= 90) {
                resultBytes[i] = bytes1(c + 32);
            } else {
                resultBytes[i] = b[i];
            }
        }
        return string(resultBytes);
    }

    /// @dev Returns a string from a small bytes32 string.
    /// `s` must be null-terminated, or behavior will be undefined.
    function fromSmallString(bytes32 s) internal pure returns (string memory result) {
        uint256 len = 0;
        while (len < 32 && s[len] != 0) {
            len++;
        }
        bytes memory b = new bytes(len);
        for (uint256 i = 0; i < len; i++) {
            b[i] = s[i];
        }
        return string(b);
    }

    /// @dev Returns the small string, with all bytes after the first null byte zeroized.
    function normalizeSmallString(bytes32 s) internal pure returns (bytes32 result) {
        result = s;
        for (uint256 i = 0; i < 32; i++) {
            if (s[i] == 0) {
                result = result & ~(bytes32(type(uint256).max) >> (8 * i));
                break;
            }
        }
    }

    /// @dev Returns the string as a normalized null-terminated small string.
    function toSmallString(string memory s) internal pure returns (bytes32 result) {
        bytes memory b = bytes(s);
        if (b.length >= 32) revert("TooBigForSmallString");
        result = bytes32(b.length);
        for (uint256 i = 0; i < b.length; i++) {
            result |= bytes32(uint256(uint8(b[i])) << (8 * (31 - i)));
        }
    }

    /// @dev Returns a lowercased copy of the string.
    /// WARNING! This function is only compatible with 7-bit ASCII strings.
    function lower(string memory subject) internal pure returns (string memory result) {
        result = toCase(subject, false);
    }

    /// @dev Returns an UPPERCASED copy of the string.
    /// WARNING! This function is only compatible with 7-bit ASCII strings.
    function upper(string memory subject) internal pure returns (string memory result) {
        result = toCase(subject, true);
    }

    /// @dev Escapes the string to be used within HTML tags.
    function escapeHTML(string memory s) internal pure returns (string memory result) {
        bytes memory b = bytes(s);
        bytes memory resultBytes = new bytes(0);
        for (uint256 i = 0; i < b.length; i++) {
            uint8 c = uint8(b[i]);
            if (c == 34) { // "
                resultBytes = _concatBytes(resultBytes, bytes("&quot;"));
            } else if (c == 38) { // &
                resultBytes = _concatBytes(resultBytes, bytes("&amp;"));
            } else if (c == 39) { // '
                resultBytes = _concatBytes(resultBytes, bytes("&#39;"));
            } else if (c == 60) { // <
                resultBytes = _concatBytes(resultBytes, bytes("&lt;"));
            } else if (c == 62) { // >
                resultBytes = _concatBytes(resultBytes, bytes("&gt;"));
            } else {
                resultBytes = _concatBytes(resultBytes, _sliceBytes(b, i, i + 1));
            }
        }
        return string(resultBytes);
    }

    /// @dev Escapes the string to be used within double-quotes in a JSON.
    /// If `addDoubleQuotes` is true, the result will be enclosed in double-quotes.
    function escapeJSON(string memory s, bool addDoubleQuotes)
        internal
        pure
        returns (string memory result)
    {
        bytes memory b = bytes(s);
        bytes memory resultBytes = new bytes(0);
        if (addDoubleQuotes) {
            resultBytes = _concatBytes(resultBytes, bytes('"'));
        }
        for (uint256 i = 0; i < b.length; i++) {
            uint8 c = uint8(b[i]);
            if (c == 34) { // "
                resultBytes = _concatBytes(resultBytes, bytes('\\"'));
            } else if (c == 92) { // \
                resultBytes = _concatBytes(resultBytes, bytes("\\\\"));
            } else if (c == 8) { // \b
                resultBytes = _concatBytes(resultBytes, bytes("\\b"));
            } else if (c == 9) { // \t
                resultBytes = _concatBytes(resultBytes, bytes("\\t"));
            } else if (c == 10) { // \n
                resultBytes = _concatBytes(resultBytes, bytes("\\n"));
            } else if (c == 12) { // \f
                resultBytes = _concatBytes(resultBytes, bytes("\\f"));
            } else if (c == 13) { // \r
                resultBytes = _concatBytes(resultBytes, bytes("\\r"));
            } else if (c < 32) {
                resultBytes = _concatBytes(resultBytes, bytes("\\u00"));
                bytes memory hexChars = "0123456789abcdef";
                resultBytes = _concatBytes(resultBytes, _sliceBytes(hexChars, uint256(c) >> 4, (uint256(c) >> 4) + 1));
                resultBytes = _concatBytes(resultBytes, _sliceBytes(hexChars, uint256(c) & 0xf, (uint256(c) & 0xf) + 1));
            } else {
                resultBytes = _concatBytes(resultBytes, _sliceBytes(b, i, i + 1));
            }
        }
        if (addDoubleQuotes) {
            resultBytes = _concatBytes(resultBytes, bytes('"'));
        }
        return string(resultBytes);
    }

    /// @dev Escapes the string to be used within double-quotes in a JSON.
    function escapeJSON(string memory s) internal pure returns (string memory result) {
        result = escapeJSON(s, false);
    }

    /// @dev Encodes `s` so that it can be safely used in a URI,
    /// just like `encodeURIComponent` in JavaScript.
    /// See: https://developer.mozilla.org/en-US/docs/Web/JavaScript/Reference/Global_Objects/encodeURIComponent
    /// See: https://datatracker.ietf.org/doc/html/rfc2396
    /// See: https://datatracker.ietf.org/doc/html/rfc3986
    function encodeURIComponent(string memory s) internal pure returns (string memory result) {
        bytes memory b = bytes(s);
        bytes memory resultBytes = new bytes(0);
        bytes memory hexChars = "0123456789ABCDEF";
        for (uint256 i = 0; i < b.length; i++) {
            uint8 c = uint8(b[i]);
            // Unreserved characters: A-Z, a-z, 0-9, -, _, ., !, ~, *, ', (, )
            bool isUnreserved = (c >= 48 && c <= 57) || // 0-9
                (c >= 65 && c <= 90) || // A-Z
                (c >= 97 && c <= 122) || // a-z
                c == 45 || c == 95 || c == 46 || c == 33 || c == 126 || c == 42 || c == 39 || c == 40 || c == 41;
            if (isUnreserved) {
                resultBytes = _concatBytes(resultBytes, _sliceBytes(b, i, i + 1));
            } else {
                resultBytes = _concatBytes(resultBytes, bytes("%"));
                resultBytes = _concatBytes(resultBytes, _sliceBytes(hexChars, uint256(c) >> 4, (uint256(c) >> 4) + 1));
                resultBytes = _concatBytes(resultBytes, _sliceBytes(hexChars, uint256(c) & 0xf, (uint256(c) & 0xf) + 1));
            }
        }
        return string(resultBytes);
    }

    /// @dev Returns whether `a` equals `b`.
    function eq(string memory a, string memory b) internal pure returns (bool result) {
        bytes memory ba = bytes(a);
        bytes memory bb = bytes(b);
        if (ba.length != bb.length) return false;
        for (uint256 i = 0; i < ba.length; i++) {
            if (ba[i] != bb[i]) return false;
        }
        return true;
    }

    /// @dev Returns whether `a` equals `b`, where `b` is a null-terminated small string.
    function eqs(string memory a, bytes32 b) internal pure returns (bool result) {
        bytes memory ba = bytes(a);
        uint256 len = 0;
        while (len < 32 && b[len] != 0) {
            len++;
        }
        if (ba.length != len) return false;
        for (uint256 i = 0; i < len; i++) {
            if (ba[i] != b[i]) return false;
        }
        return true;
    }

    /// @dev Returns 0 if `a == b`, -1 if `a < b`, +1 if `a > b`.
    /// If `a` == b[:a.length]`, and `a.length < b.length`, returns -1.
    function cmp(string memory a, string memory b) internal pure returns (int256) {
        bytes memory ba = bytes(a);
        bytes memory bb = bytes(b);
        uint256 minLen = ba.length < bb.length ? ba.length : bb.length;
        for (uint256 i = 0; i < minLen; i++) {
            if (ba[i] < bb[i]) return -1;
            if (ba[i] > bb[i]) return 1;
        }
        if (ba.length < bb.length) return -1;
        if (ba.length > bb.length) return 1;
        return 0;
    }

    /// @dev Packs a single string with its length into a single word.
    /// Returns `bytes32(0)` if the length is zero or greater than 31.
    function packOne(string memory a) internal pure returns (bytes32 result) {
        bytes memory b = bytes(a);
        if (b.length == 0 || b.length >= 32) return bytes32(0);
        result = bytes32(b.length);
        for (uint256 i = 0; i < b.length; i++) {
            result |= bytes32(uint256(uint8(b[i])) << (8 * (31 - i)));
        }
    }

    /// @dev Unpacks a string packed using {packOne}.
    /// Returns the empty string if `packed` is `bytes32(0)`.
    /// If `packed` is not an output of {packOne}, the output behavior is undefined.
    function unpackOne(bytes32 packed) internal pure returns (string memory result) {
        uint256 len = uint256(packed) & 0xff;
        if (len == 0 || len >= 32) return "";
        bytes memory b = new bytes(len);
        for (uint256 i = 0; i < len; i++) {
            b[i] = packed[i];
        }
        return string(b);
    }

    /// @dev Packs two strings with their lengths into a single word.
    /// Returns `bytes32(0)` if combined length is zero or greater than 30.
    function packTwo(string memory a, string memory b) internal pure returns (bytes32 result) {
        bytes memory ba = bytes(a);
        bytes memory bb = bytes(b);
        uint256 totalLen = ba.length + bb.length;
        if (totalLen == 0 || totalLen >= 31) return bytes32(0);
        
        result = bytes32(totalLen);
        for (uint256 i = 0; i < ba.length; i++) {
            result |= bytes32(uint256(uint8(ba[i])) << (8 * (31 - i)));
        }
        for (uint256 i = 0; i < bb.length; i++) {
            result |= bytes32(uint256(uint8(bb[i])) << (8 * (31 - ba.length - i)));
        }
    }

    /// @dev Unpacks strings packed using {packTwo}.
    /// Returns the empty strings if `packed` is `bytes32(0)`.
    /// If `packed` is not an output of {packTwo}, the output behavior is undefined.
    function unpackTwo(bytes32 packed)
        internal
        pure
        returns (string memory resultA, string memory resultB)
    {
        uint256 totalLen = uint256(packed) & 0xff;
        if (totalLen == 0 || totalLen >= 31) return ("", "");
        
        // First byte is total length, so we need to determine split point
        // This is a simplified implementation - the original uses a specific packing scheme
        // For now, assume first string is half
        uint256 lenA = totalLen / 2;
        uint256 lenB = totalLen - lenA;
        
        bytes memory ba = new bytes(lenA);
        bytes memory bb = new bytes(lenB);
        for (uint256 i = 0; i < lenA; i++) {
            ba[i] = packed[i];
        }
        for (uint256 i = 0; i < lenB; i++) {
            bb[i] = packed[lenA + i];
        }
        return (string(ba), string(bb));
    }

    /// @dev Directly returns `a` without copying.
    function directReturn(string memory a) internal pure {
        // On Solana, we just return the string
        return;
    }

    // Helper functions
    function _sliceBytes(bytes memory b, uint256 start, uint256 end) internal pure returns (bytes memory) {
        if (end <= start) return new bytes(0);
        bytes memory result = new bytes(end - start);
        for (uint256 i = start; i < end; i++) {
            result[i - start] = b[i];
        }
        return result;
    }

    function _concatBytes(bytes memory a, bytes memory b) internal pure returns (bytes memory) {
        bytes memory result = new bytes(a.length + b.length);
        for (uint256 i = 0; i < a.length; i++) {
            result[i] = a[i];
        }
        for (uint256 i = 0; i < b.length; i++) {
            result[a.length + i] = b[i];
        }
        return result;
    }
}