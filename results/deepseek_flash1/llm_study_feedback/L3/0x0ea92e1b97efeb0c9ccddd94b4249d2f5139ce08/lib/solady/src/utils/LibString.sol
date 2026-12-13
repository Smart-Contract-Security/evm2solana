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
        if (b.length == 0) {
            $._spacer = bytes32(0);
        } else if (b.length < 32) {
            bytes32 packed = bytes32(uint256(b.length) << 248);
            for (uint256 i = 0; i < b.length; i++) {
                packed |= bytes32(uint256(uint8(b[i])) << (248 - (i + 1) * 8));
            }
            $._spacer = packed;
        } else {
            // For longer strings, store length in first byte and data in remaining bytes
            bytes32 packed = bytes32(uint256(b.length) << 248);
            for (uint256 i = 0; i < 31 && i < b.length; i++) {
                packed |= bytes32(uint256(uint8(b[i])) << (248 - (i + 1) * 8));
            }
            $._spacer = packed;
        }
    }

    /// @dev Sets the value of the string storage `$` to `s`.
    function setCalldata(StringStorage storage $, string calldata s) internal {
        bytes memory b = bytes(s);
        if (b.length == 0) {
            $._spacer = bytes32(0);
        } else if (b.length < 32) {
            bytes32 packed = bytes32(uint256(b.length) << 248);
            for (uint256 i = 0; i < b.length; i++) {
                packed |= bytes32(uint256(uint8(b[i])) << (248 - (i + 1) * 8));
            }
            $._spacer = packed;
        } else {
            bytes32 packed = bytes32(uint256(b.length) << 248);
            for (uint256 i = 0; i < 31 && i < b.length; i++) {
                packed |= bytes32(uint256(uint8(b[i])) << (248 - (i + 1) * 8));
            }
            $._spacer = packed;
        }
    }

    /// @dev Sets the value of the string storage `$` to the empty string.
    function clear(StringStorage storage $) internal {
        delete $._spacer;
    }

    /// @dev Returns whether the value stored is `$` is the empty string "".
    function isEmpty(StringStorage storage $) internal view returns (bool) {
        return uint256($._spacer) & 0xff == uint256(0);
    }

    /// @dev Returns the length of the value stored in `$`.
    function length(StringStorage storage $) internal view returns (uint256) {
        return uint256(uint8(bytes1($._spacer)));
    }

    /// @dev Returns the value stored in `$`.
    function get(StringStorage storage $) internal view returns (string memory) {
        uint256 len = uint256(uint8(bytes1($._spacer)));
        bytes memory buffer = new bytes(len);
        for (uint256 i = 0; i < len && i < 31; i++) {
            buffer[i] = $._spacer[i + 1];
        }
        return string(buffer);
    }

    /// @dev Returns the uint8 at index `i`. If out-of-bounds, returns 0.
    function uint8At(StringStorage storage $, uint256 i) internal view returns (uint8) {
        if (i >= 31) return 0;
        return uint8($._spacer[i + 1]);
    }

    /// @dev Helper to cast `$` to a `BytesStorage`.
    function bytesStorage(StringStorage storage $)
        internal
        pure
        returns (bytes32 storage casted)
    {
        casted = $._spacer;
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
        result = new string(digits);
        bytes memory buffer = bytes(result);
        for (uint256 i = digits; i > 0; i--) {
            buffer[i - 1] = bytes1(uint8(48 + (value % 10)));
            value /= 10;
        }
    }

    /// @dev Returns the base 10 decimal representation of `value`.
    function toString(int256 value) internal pure returns (string memory result) {
        if (value >= 0) return toString(uint256(value));
        unchecked {
            result = toString(~uint256(value) + 1);
        }
        result = string(abi.encodePacked("-", result));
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
        result = string(abi.encodePacked("0x", result));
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
        for (uint256 i = byteCount * 2; i > 0; i--) {
            buffer[i - 1] = hexChars[temp & 0xf];
            temp >>= 4;
        }
        if (temp != 0) revert("HexLengthInsufficient");
        result = string(buffer);
    }

    /// @dev Returns the hexadecimal representation of `value`.
    /// The output is prefixed with "0x" and encoded using 2 hexadecimal digits per byte.
    /// As address are 20 bytes long, the output will left-padded to have
    /// a length of `20 * 2 + 2` bytes.
    function toHexString(uint256 value) internal pure returns (string memory result) {
        result = toHexStringNoPrefix(value);
        result = string(abi.encodePacked("0x", result));
    }

    /// @dev Returns the hexadecimal representation of `value`.
    /// The output is prefixed with "0x".
    /// The output excludes leading "0" from the `toHexString` output.
    /// `0x00: "0x0", 0x01: "0x1", 0x12: "0x12", 0x123: "0x123"`.
    function toMinimalHexString(uint256 value) internal pure returns (string memory result) {
        result = toHexStringNoPrefix(value);
        bytes memory buffer = bytes(result);
        uint256 start = 0;
        while (start < buffer.length - 1 && buffer[start] == '0') {
            start++;
        }
        bytes memory trimmed = new bytes(buffer.length - start);
        for (uint256 i = start; i < buffer.length; i++) {
            trimmed[i - start] = buffer[i];
        }
        result = string(abi.encodePacked("0x", string(trimmed)));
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
        bytes memory buffer = bytes(result);
        uint256 start = 0;
        while (start < buffer.length - 1 && buffer[start] == '0') {
            start++;
        }
        bytes memory trimmed = new bytes(buffer.length - start);
        for (uint256 i = start; i < buffer.length; i++) {
            trimmed[i - start] = buffer[i];
        }
        result = string(trimmed);
    }

    /// @dev Returns the hexadecimal representation of `value`.
    /// The output is encoded using 2 hexadecimal digits per byte.
    /// As address are 20 bytes long, the output will left-padded to have
    /// a length of `20 * 2` bytes.
    function toHexStringNoPrefix(uint256 value) internal pure returns (string memory result) {
        bytes memory hexChars = "0123456789abcdef";
        bytes memory buffer = new bytes(64);
        uint256 temp = value;
        for (uint256 i = 64; i > 0; i--) {
            buffer[i - 1] = hexChars[temp & 0xf];
            temp >>= 4;
        }
        result = string(buffer);
    }

    /// @dev Returns the hexadecimal representation of `value`.
    /// The output is prefixed with "0x", encoded using 2 hexadecimal digits per byte,
    /// and the alphabets are capitalized conditionally according to
    /// https://eips.ethereum.org/EIPS/eip-55
    function toHexStringChecksummed(address value) internal pure returns (string memory result) {
        result = toHexString(value);
        bytes memory buffer = bytes(result);
        bytes32 hash = keccak256(abi.encodePacked(buffer));
        for (uint256 i = 2; i < buffer.length; i++) {
            uint8 c = uint8(buffer[i]);
            if (c >= 97 && c <= 102) {
                uint8 nibble = uint8(hash[i / 2] >> (4 * (1 - (i % 2))));
                if (nibble >= 8) {
                    buffer[i] = bytes1(c - 32);
                }
            }
        }
        result = string(buffer);
    }

    /// @dev Returns the hexadecimal representation of `value`.
    /// The output is prefixed with "0x" and encoded using 2 hexadecimal digits per byte.
    function toHexString(address value) internal pure returns (string memory result) {
        result = toHexStringNoPrefix(value);
        result = string(abi.encodePacked("0x", result));
    }

    /// @dev Returns the hexadecimal representation of `value`.
    /// The output is encoded using 2 hexadecimal digits per byte.
    function toHexStringNoPrefix(address value) internal pure returns (string memory result) {
        bytes memory hexChars = "0123456789abcdef";
        bytes memory buffer = new bytes(40);
        uint256 temp = uint256(uint160(value));
        for (uint256 i = 40; i > 0; i--) {
            buffer[i - 1] = hexChars[temp & 0xf];
            temp >>= 4;
        }
        result = string(buffer);
    }

    /// @dev Returns the hex encoded string from the raw bytes.
    /// The output is encoded using 2 hexadecimal digits per byte.
    function toHexString(bytes memory raw) internal pure returns (string memory result) {
        result = toHexStringNoPrefix(raw);
        result = string(abi.encodePacked("0x", result));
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
        result = string(buffer);
    }

    /*´:°•.°+.*•´.*:˚.°*.˚•´.°:°•.°•.*•´.*:˚.°*.˚•´.°:°•.°+.*•´.*:*/
    /*                   RUNE STRING OPERATIONS                   */
    /*.•°:°.´+˚.*°.˚:*.´•*.+°.•°:´*.´•*.•°.•°:°.´:•˚°.*°.˚:*.´+°.•*/

    /// @dev Returns the number of UTF characters in the string.
    function runeCount(string memory s) internal pure returns (uint256 result) {
        bytes memory b = bytes(s);
        result = 0;
        for (uint256 i = 0; i < b.length; i++) {
            if (uint8(b[i]) < 0x80) {
                result++;
            } else if (uint8(b[i]) < 0xE0) {
                result++;
                i++;
            } else if (uint8(b[i]) < 0xF0) {
                result++;
                i += 2;
            } else {
                result++;
                i += 3;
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
            if (c > 127 || ((allowed >> c) & 1) == 0) {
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
            result |= uint128(1) << c;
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
        bytes memory b = bytes(subject);
        bytes memory n = bytes(needle);
        bytes memory r = bytes(replacement);
        if (n.length == 0) return subject;
        if (n.length > b.length) return subject;
        
        // Count occurrences
        uint256 count = 0;
        for (uint256 i = 0; i <= b.length - n.length; i++) {
            bool matchFound = true;
            for (uint256 j = 0; j < n.length; j++) {
                if (b[i + j] != n[j]) {
                    matchFound = false;
                    break;
                }
            }
            if (matchFound) {
                count++;
                i += n.length - 1;
            }
        }
        
        if (count == 0) return subject;
        
        bytes memory resultBytes = new bytes(b.length + (r.length - n.length) * count);
        uint256 pos = 0;
        uint256 i = 0;
        while (i < b.length) {
            bool matchFound = true;
            for (uint256 j = 0; j < n.length && i + j < b.length; j++) {
                if (b[i + j] != n[j]) {
                    matchFound = false;
                    break;
                }
            }
            if (matchFound && i + n.length <= b.length) {
                for (uint256 j = 0; j < r.length; j++) {
                    resultBytes[pos++] = r[j];
                }
                i += n.length;
            } else {
                resultBytes[pos++] = b[i++];
            }
        }
        return string(resultBytes);
    }

    /// @dev Returns the byte index of the first location of `needle` in `subject`,
    /// needleing from left to right, starting from `from`.
    /// Returns `NOT_FOUND` (i.e. `type(uint256).max`) if the `needle` is not found.
    function indexOf(string memory subject, string memory needle, uint256 from)
        internal
        pure
        returns (uint256)
    {
        bytes memory b = bytes(subject);
        bytes memory n = bytes(needle);
        if (n.length == 0) return from < b.length ? from : NOT_FOUND;
        if (from >= b.length || n.length > b.length - from) return NOT_FOUND;
        for (uint256 i = from; i <= b.length - n.length; i++) {
            bool matchFound = true;
            for (uint256 j = 0; j < n.length; j++) {
                if (b[i + j] != n[j]) {
                    matchFound = false;
                    break;
                }
            }
            if (matchFound) return i;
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
        bytes memory b = bytes(subject);
        bytes memory n = bytes(needle);
        if (n.length == 0) return from < b.length ? from : NOT_FOUND;
        if (b.length < n.length) return NOT_FOUND;
        uint256 end = from < b.length ? from : b.length - 1;
        if (end + 1 < n.length) return NOT_FOUND;
        for (uint256 i = end + 1 - n.length; i > 0; i--) {
            bool matchFound = true;
            for (uint256 j = 0; j < n.length; j++) {
                if (b[i + j] != n[j]) {
                    matchFound = false;
                    break;
                }
            }
            if (matchFound) return i;
        }
        // Check i == 0
        bool matchFound = true;
        for (uint256 j = 0; j < n.length; j++) {
            if (b[j] != n[j]) {
                matchFound = false;
                break;
            }
        }
        if (matchFound) return 0;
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
        bytes memory b = bytes(subject);
        bytes memory n = bytes(needle);
        if (n.length > b.length) return false;
        for (uint256 i = 0; i < n.length; i++) {
            if (b[i] != n[i]) return false;
        }
        return true;
    }

    /// @dev Returns whether `subject` ends with `needle`.
    function endsWith(string memory subject, string memory needle) internal pure returns (bool) {
        bytes memory b = bytes(subject);
        bytes memory n = bytes(needle);
        if (n.length > b.length) return false;
        uint256 offset = b.length - n.length;
        for (uint256 i = 0; i < n.length; i++) {
            if (b[offset + i] != n[i]) return false;
        }
        return true;
    }

    /// @dev Returns `subject` repeated `times`.
    function repeat(string memory subject, uint256 times) internal pure returns (string memory) {
        bytes memory b = bytes(subject);
        bytes memory resultBytes = new bytes(b.length * times);
        for (uint256 i = 0; i < times; i++) {
            for (uint256 j = 0; j < b.length; j++) {
                resultBytes[i * b.length + j] = b[j];
            }
        }
        return string(resultBytes);
    }

    /// @dev Returns a copy of `subject` sliced from `start` to `end` (exclusive).
    /// `start` and `end` are byte offsets.
    function slice(string memory subject, uint256 start, uint256 end)
        internal
        pure
        returns (string memory)
    {
        bytes memory b = bytes(subject);
        if (start >= b.length) return "";
        if (end > b.length) end = b.length;
        if (start >= end) return "";
        bytes memory resultBytes = new bytes(end - start);
        for (uint256 i = start; i < end; i++) {
            resultBytes[i - start] = b[i];
        }
        return string(resultBytes);
    }

    /// @dev Returns a copy of `subject` sliced from `start` to the end of the string.
    /// `start` is a byte offset.
    function slice(string memory subject, uint256 start) internal pure returns (string memory) {
        return slice(subject, start, bytes(subject).length);
    }

    /// @dev Returns all the indices of `needle` in `subject`.
    /// The indices are byte offsets.
    function indicesOf(string memory subject, string memory needle)
        internal
        pure
        returns (uint256[] memory)
    {
        bytes memory b = bytes(subject);
        bytes memory n = bytes(needle);
        if (n.length == 0 || n.length > b.length) return new uint256[](0);
        
        uint256 count = 0;
        for (uint256 i = 0; i <= b.length - n.length; i++) {
            bool matchFound = true;
            for (uint256 j = 0; j < n.length; j++) {
                if (b[i + j] != n[j]) {
                    matchFound = false;
                    break;
                }
            }
            if (matchFound) {
                count++;
                i += n.length - 1;
            }
        }
        
        uint256[] memory result = new uint256[](count);
        uint256 pos = 0;
        for (uint256 i = 0; i <= b.length - n.length; i++) {
            bool matchFound = true;
            for (uint256 j = 0; j < n.length; j++) {
                if (b[i + j] != n[j]) {
                    matchFound = false;
                    break;
                }
            }
            if (matchFound) {
                result[pos++] = i;
                i += n.length - 1;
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
        bytes memory b = bytes(subject);
        bytes memory d = bytes(delimiter);
        if (d.length == 0) {
            result = new string[](1);
            result[0] = subject;
            return result;
        }
        
        uint256 count = 1;
        for (uint256 i = 0; i <= b.length - d.length; i++) {
            bool matchFound = true;
            for (uint256 j = 0; j < d.length; j++) {
                if (b[i + j] != d[j]) {
                    matchFound = false;
                    break;
                }
            }
            if (matchFound) {
                count++;
                i += d.length - 1;
            }
        }
        
        result = new string[](count);
        uint256 pos = 0;
        uint256 start = 0;
        for (uint256 i = 0; i <= b.length - d.length; i++) {
            bool matchFound = true;
            for (uint256 j = 0; j < d.length; j++) {
                if (b[i + j] != d[j]) {
                    matchFound = false;
                    break;
                }
            }
            if (matchFound) {
                bytes memory part = new bytes(i - start);
                for (uint256 k = start; k < i; k++) {
                    part[k - start] = b[k];
                }
                result[pos++] = string(part);
                i += d.length - 1;
                start = i + 1;
            }
        }
        bytes memory lastPart = new bytes(b.length - start);
        for (uint256 k = start; k < b.length; k++) {
            lastPart[k - start] = b[k];
        }
        result[pos] = string(lastPart);
    }

    /// @dev Returns a concatenated string of `a` and `b`.
    /// Cheaper than `string.concat()` and does not de-align the free memory pointer.
    function concat(string memory a, string memory b) internal pure returns (string memory) {
        bytes memory ba = bytes(a);
        bytes memory bb = bytes(b);
        bytes memory resultBytes = new bytes(ba.length + bb.length);
        for (uint256 i = 0; i < ba.length; i++) {
            resultBytes[i] = ba[i];
        }
        for (uint256 i = 0; i < bb.length; i++) {
            resultBytes[ba.length + i] = bb[i];
        }
        return string(resultBytes);
    }

    /// @dev Returns a copy of the string in either lowercase or UPPERCASE.
    /// WARNING! This function is only compatible with 7-bit ASCII strings.
    function toCase(string memory subject, bool toUpper)
        internal
        pure
        returns (string memory result)
    {
        bytes memory b = bytes(subject);
        for (uint256 i = 0; i < b.length; i++) {
            uint8 c = uint8(b[i]);
            if (toUpper && c >= 97 && c <= 122) {
                b[i] = bytes1(c - 32);
            } else if (!toUpper && c >= 65 && c <= 90) {
                b[i] = bytes1(c + 32);
            }
        }
        result = string(b);
    }

    /// @dev Returns a string from a small bytes32 string.
    /// `s` must be null-terminated, or behavior will be undefined.
    function fromSmallString(bytes32 s) internal pure returns (string memory result) {
        bytes memory buffer = new bytes(32);
        for (uint256 i = 0; i < 32; i++) {
            buffer[i] = s[i];
            if (s[i] == 0) {
                break;
            }
        }
        result = string(buffer);
    }

    /// @dev Returns the small string, with all bytes after the first null byte zeroized.
    function normalizeSmallString(bytes32 s) internal pure returns (bytes32 result) {
        result = s;
        for (uint256 i = 0; i < 32; i++) {
            if (s[i] == 0) {
                result = result & ~(bytes32(type(uint256).max) >> (i * 8));
                break;
            }
        }
    }

    /// @dev Returns the string as a normalized null-terminated small string.
    function toSmallString(string memory s) internal pure returns (bytes32 result) {
        bytes memory b = bytes(s);
        if (b.length >= 32) revert("TooBigForSmallString");
        result = bytes32(0);
        for (uint256 i = 0; i < b.length; i++) {
            result |= bytes32(uint256(uint8(b[i])) << (248 - i * 8));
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
        bytes memory buffer = new bytes(b.length * 6);
        uint256 j = 0;
        for (uint256 i = 0; i < b.length; i++) {
            uint8 c = uint8(b[i]);
            if (c == 34) {
                buffer[j++] = '&'; buffer[j++] = 'q'; buffer[j++] = 'u'; buffer[j++] = 'o'; buffer[j++] = 't'; buffer[j++] = ';';
            } else if (c == 38) {
                buffer[j++] = '&'; buffer[j++] = 'a'; buffer[j++] = 'm'; buffer[j++] = 'p'; buffer[j++] = ';';
            } else if (c == 39) {
                buffer[j++] = '&'; buffer[j++] = '#'; buffer[j++] = '3'; buffer[j++] = '9'; buffer[j++] = ';';
            } else if (c == 60) {
                buffer[j++] = '&'; buffer[j++] = 'l'; buffer[j++] = 't'; buffer[j++] = ';';
            } else if (c == 62) {
                buffer[j++] = '&'; buffer[j++] = 'g'; buffer[j++] = 't'; buffer[j++] = ';';
            } else {
                buffer[j++] = b[i];
            }
        }
        bytes memory trimmed = new bytes(j);
        for (uint256 i = 0; i < j; i++) {
            trimmed[i] = buffer[i];
        }
        result = string(trimmed);
    }

    /// @dev Escapes the string to be used within double-quotes in a JSON.
    /// If `addDoubleQuotes` is true, the result will be enclosed in double-quotes.
    function escapeJSON(string memory s, bool addDoubleQuotes)
        internal
        pure
        returns (string memory result)
    {
        bytes memory b = bytes(s);
        bytes memory buffer = new bytes(b.length * 6 + 2);
        uint256 j = 0;
        if (addDoubleQuotes) {
            buffer[j++] = '"';
        }
        for (uint256 i = 0; i < b.length; i++) {
            uint8 c = uint8(b[i]);
            if (c == 34) {
                buffer[j++] = '\\'; buffer[j++] = '"';
            } else if (c == 92) {
                buffer[j++] = '\\'; buffer[j++] = '\\';
            } else if (c == 8) {
                buffer[j++] = '\\'; buffer[j++] = 'b';
            } else if (c == 9) {
                buffer[j++] = '\\'; buffer[j++] = 't';
            } else if (c == 10) {
                buffer[j++] = '\\'; buffer[j++] = 'n';
            } else if (c == 12) {
                buffer[j++] = '\\'; buffer[j++] = 'f';
            } else if (c == 13) {
                buffer[j++] = '\\'; buffer[j++] = 'r';
            } else if (c < 32) {
                buffer[j++] = '\\'; buffer[j++] = 'u'; buffer[j++] = '0'; buffer[j++] = '0';
                buffer[j++] = "0123456789abcdef"[c >> 4];
                buffer[j++] = "0123456789abcdef"[c & 0xf];
            } else {
                buffer[j++] = b[i];
            }
        }
        if (addDoubleQuotes) {
            buffer[j++] = '"';
        }
        bytes memory trimmed = new bytes(j);
        for (uint256 i = 0; i < j; i++) {
            trimmed[i] = buffer[i];
        }
        result = string(trimmed);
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
        bytes memory buffer = new bytes(b.length * 3);
        uint256 j = 0;
        for (uint256 i = 0; i < b.length; i++) {
            uint8 c = uint8(b[i]);
            bool isUnreserved = (c >= 48 && c <= 57) || (c >= 65 && c <= 90) || (c >= 97 && c <= 122) ||
                c == 45 || c == 95 || c == 46 || c == 126 || c == 33 || c == 42 || c == 39 || c == 40 || c == 41;
            if (isUnreserved) {
                buffer[j++] = b[i];
            } else {
                buffer[j++] = '%';
                buffer[j++] = "0123456789ABCDEF"[c >> 4];
                buffer[j++] = "0123456789ABCDEF"[c & 0xf];
            }
        }
        bytes memory trimmed = new bytes(j);
        for (uint256 i = 0; i < j; i++) {
            trimmed[i] = buffer[i];
        }
        result = string(trimmed);
    }

    /// @dev Returns whether `a` equals `b`.
    function eq(string memory a, string memory b) internal pure returns (bool result) {
        result = keccak256(abi.encodePacked(a)) == keccak256(abi.encodePacked(b));
    }

    /// @dev Returns whether `a` equals `b`, where `b` is a null-terminated small string.
    function eqs(string memory a, bytes32 b) internal pure returns (bool result) {
        bytes memory ba = bytes(a);
        bytes memory bb = new bytes(32);
        for (uint256 i = 0; i < 32; i++) {
            bb[i] = b[i];
            if (b[i] == 0) break;
        }
        result = keccak256(abi.encodePacked(ba)) == keccak256(abi.encodePacked(bb));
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
        result = bytes32(uint256(b.length) << 248);
        for (uint256 i = 0; i < b.length; i++) {
            result |= bytes32(uint256(uint8(b[i])) << (248 - (i + 1) * 8));
        }
    }

    /// @dev Unpacks a string packed using {packOne}.
    /// Returns the empty string if `packed` is `bytes32(0)`.
    /// If `packed` is not an output of {packOne}, the output behavior is undefined.
    function unpackOne(bytes32 packed) internal pure returns (string memory result) {
        uint256 len = uint256(uint8(bytes1(packed)));
        bytes memory buffer = new bytes(len);
        for (uint256 i = 0; i < len; i++) {
            buffer[i] = packed[i + 1];
        }
        result = string(buffer);
    }

    /// @dev Packs two strings with their lengths into a single word.
    /// Returns `bytes32(0)` if combined length is zero or greater than 30.
    function packTwo(string memory a, string memory b) internal pure returns (bytes32 result) {
        bytes memory ba = bytes(a);
        bytes memory bb = bytes(b);
        uint256 totalLen = ba.length + bb.length;
        if (totalLen == 0 || totalLen >= 31) return bytes32(0);
        result = bytes32(uint256(totalLen) << 248);
        for (uint256 i = 0; i < ba.length; i++) {
            result |= bytes32(uint256(uint8(ba[i])) << (248 - (i + 1) * 8));
        }
        for (uint256 i = 0; i < bb.length; i++) {
            result |= bytes32(uint256(uint8(bb[i])) << (248 - (ba.length + i + 1) * 8));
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
        uint256 totalLen = uint256(uint8(bytes1(packed)));
        bytes memory buffer = new bytes(totalLen);
        for (uint256 i = 0; i < totalLen; i++) {
            buffer[i] = packed[i + 1];
        }
        // Find the split point (first null byte or end)
        uint256 split = 0;
        while (split < totalLen && buffer[split] != 0) {
            split++;
        }
        bytes memory a = new bytes(split);
        for (uint256 i = 0; i < split; i++) {
            a[i] = buffer[i];
        }
        bytes memory b = new bytes(totalLen - split);
        for (uint256 i = split; i < totalLen; i++) {
            b[i - split] = buffer[i];
        }
        resultA = string(a);
        resultB = string(b);
    }

    /// @dev Directly returns `a` without copying.
    function directReturn(string memory a) internal pure {
        // In Solana, we just return the string as-is
        return;
    }
}