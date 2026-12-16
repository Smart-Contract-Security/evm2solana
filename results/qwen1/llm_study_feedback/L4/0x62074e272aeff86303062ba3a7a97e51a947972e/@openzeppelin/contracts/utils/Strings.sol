// SPDX-License-Identifier: MIT
// OpenZeppelin Contracts (last updated v5.4.0) (utils/Strings.sol)

pragma solidity ^0.8.20;

library Strings {
    bytes16 private constant HEX_DIGITS = "0123456789abcdef";
    uint8 private constant ADDRESS_LENGTH = 20;
    uint256 private constant SPECIAL_CHARS_LOOKUP =
        (1 << 0x08) |
            (1 << 0x09) |
            (1 << 0x0a) |
            (1 << 0x0c) |
            (1 << 0x0d) |
            (1 << 0x22) |
            (1 << 0x5c);

    function _log10(uint256 value) private pure returns (uint256) {
        uint256 result = 0;
        if (value >= 10**64) { value /= 10**64; result += 64; }
        if (value >= 10**32) { value /= 10**32; result += 32; }
        if (value >= 10**16) { value /= 10**16; result += 16; }
        if (value >= 10**8) { value /= 10**8; result += 8; }
        if (value >= 10**4) { value /= 10**4; result += 4; }
        if (value >= 10**2) { value /= 10**2; result += 2; }
        if (value >= 10**1) { value /= 10**1; result += 1; }
        return result;
    }

    function _log256(uint256 value) private pure returns (uint256) {
        uint256 result = 0;
        if (value >> 128 > 0) { value >>= 128; result += 16; }
        if (value >> 64 > 0) { value >>= 64; result += 8; }
        if (value >> 32 > 0) { value >>= 32; result += 4; }
        if (value >> 16 > 0) { value >>= 16; result += 2; }
        if (value >> 8 > 0) { result += 1; }
        return result;
    }

    function toString(uint256 value) internal pure returns (string memory) {
        unchecked {
            if (value == 0) return "0";
            uint256 length = _log10(value) + 1;
            bytes memory buffer = new bytes(length);
            uint256 idx = length;
            while (value > 0) {
                idx--;
                buffer[idx] = bytes1(HEX_DIGITS[value % 10]);
                value /= 10;
            }
            return string(buffer);
        }
    }

    function toStringSigned(int256 value) internal pure returns (string memory) {
        if (value < 0) {
            uint256 absVal;
            if (value == type(int256).min) {
                absVal = uint256(type(int256).max) + 1;
            } else {
                absVal = uint256(-value);
            }
            return string.concat("-", toString(absVal));
        } else {
            return toString(uint256(value));
        }
    }

    function toHexString(uint256 value) internal pure returns (string memory) {
        unchecked {
            return toHexString(value, _log256(value) + 1);
        }
    }

    function toHexString(uint256 value, uint256 length) internal pure returns (string memory) {
        uint256 localValue = value;
        bytes memory buffer = new bytes(2 * length + 2);
        buffer[0] = 0x30;
        buffer[1] = 0x78;
        for (uint256 i = 2 * length + 1; i > 1; --i) {
            buffer[i] = bytes1(HEX_DIGITS[localValue & 0xf]);
            localValue >>= 4;
        }
        if (localValue != 0) {
            revert("StringsInsufficientHexLength");
        }
        return string(buffer);
    }

    function toHexString(address addr) internal pure returns (string memory) {
        return toHexString(uint256(uint160(addr)), ADDRESS_LENGTH);
    }

    function toChecksumHexString(address addr) internal pure returns (string memory) {
        bytes memory buffer = bytes(toHexString(addr));
        uint256 len = buffer.length - 2;
        bytes memory sliced = new bytes(len);
        for (uint256 i = 0; i < len; ++i) {
            sliced[i] = buffer[i + 2];
        }
        bytes32 hashValue = keccak256(sliced);
        for (uint256 i = 41; i > 1; --i) {
            uint8 b = uint8(hashValue[(41 - i) / 2]);
            uint8 nibble = (i % 2 == 0) ? (b >> 4) : (b & 0x0f);
            if (nibble > 7 && uint8(buffer[i]) > 96) {
                buffer[i] = bytes1(uint8(buffer[i]) ^ 0x20);
            }
        }
        return string(buffer);
    }

    function equal(string memory a, string memory b) internal pure returns (bool) {
        return bytes(a).length == bytes(b).length && keccak256(bytes(a)) == keccak256(bytes(b));
    }

    function parseUint(string memory input) internal pure returns (uint256) {
        return parseUint(input, 0, bytes(input).length);
    }

    function parseUint(string memory input, uint256 begin, uint256 end) internal pure returns (uint256) {
        (bool success, uint256 value) = tryParseUint(input, begin, end);
        if (!success) revert("StringsInvalidChar");
        return value;
    }

    function tryParseUint(string memory input) internal pure returns (bool success, uint256 value) {
        return _tryParseUintUncheckedBounds(input, 0, bytes(input).length);
    }

    function tryParseUint(
        string memory input,
        uint256 begin,
        uint256 end
    ) internal pure returns (bool success, uint256 value) {
        if (end > bytes(input).length || begin > end) return (false, 0);
        return _tryParseUintUncheckedBounds(input, begin, end);
    }

    function _tryParseUintUncheckedBounds(
        string memory input,
        uint256 begin,
        uint256 end
    ) private pure returns (bool success, uint256 value) {
        bytes memory buffer = bytes(input);
        uint256 result = 0;
        for (uint256 i = begin; i < end; ++i) {
            uint8 chr = _tryParseChr(buffer[i]);
            if (chr > 9) return (false, 0);
            result *= 10;
            result += chr;
        }
        return (true, result);
    }

    function parseInt(string memory input) internal pure returns (int256) {
        return parseInt(input, 0, bytes(input).length);
    }

    function parseInt(string memory input, uint256 begin, uint256 end) internal pure returns (int256) {
        (bool success, int256 value) = tryParseInt(input, begin, end);
        if (!success) revert("StringsInvalidChar");
        return value;
    }

    function tryParseInt(string memory input) internal pure returns (bool success, int256 value) {
        return _tryParseIntUncheckedBounds(input, 0, bytes(input).length);
    }

    uint256 private constant ABS_MIN_INT256 = 2 ** 255;

    function tryParseInt(
        string memory input,
        uint256 begin,
        uint256 end
    ) internal pure returns (bool success, int256 value) {
        if (end > bytes(input).length || begin > end) return (false, 0);
        return _tryParseIntUncheckedBounds(input, begin, end);
    }

    function _tryParseIntUncheckedBounds(
        string memory input,
        uint256 begin,
        uint256 end
    ) private pure returns (bool success, int256 value) {
        bytes memory buffer = bytes(input);
        uint8 sign = begin == end ? 0 : uint8(buffer[begin]);
        bool positiveSign = sign == 43;
        bool negativeSign = sign == 45;
        uint256 offset = (positiveSign || negativeSign) ? 1 : 0;

        (bool absSuccess, uint256 absValue) = tryParseUint(input, begin + offset, end);

        if (absSuccess && absValue < ABS_MIN_INT256) {
            return (true, negativeSign ? -int256(absValue) : int256(absValue));
        } else if (absSuccess && negativeSign && absValue == ABS_MIN_INT256) {
            return (true, type(int256).min);
        } else return (false, 0);
    }

    function parseHexUint(string memory input) internal pure returns (uint256) {
        return parseHexUint(input, 0, bytes(input).length);
    }

    function parseHexUint(string memory input, uint256 begin, uint256 end) internal pure returns (uint256) {
        (bool success, uint256 value) = tryParseHexUint(input, begin, end);
        if (!success) revert("StringsInvalidChar");
        return value;
    }

    function tryParseHexUint(string memory input) internal pure returns (bool success, uint256 value) {
        return _tryParseHexUintUncheckedBounds(input, 0, bytes(input).length);
    }

    function tryParseHexUint(
        string memory input,
        uint256 begin,
        uint256 end
    ) internal pure returns (bool success, uint256 value) {
        if (end > bytes(input).length || begin > end) return (false, 0);
        return _tryParseHexUintUncheckedBounds(input, begin, end);
    }

    function _tryParseHexUintUncheckedBounds(
        string memory input,
        uint256 begin,
        uint256 end
    ) private pure returns (bool success, uint256 value) {
        bytes memory buffer = bytes(input);
        bool hasPrefix = (end > begin + 1) && buffer[begin] == 0x30 && buffer[begin + 1] == 0x78;
        uint256 offset = hasPrefix ? 2 : 0;

        uint256 result = 0;
        for (uint256 i = begin + offset; i < end; ++i) {
            uint8 chr = _tryParseChr(buffer[i]);
            if (chr > 15) return (false, 0);
            result *= 16;
            unchecked {
                result += chr;
            }
        }
        return (true, result);
    }

    function parseAddress(string memory input) internal pure returns (address) {
        return parseAddress(input, 0, bytes(input).length);
    }

    function parseAddress(string memory input, uint256 begin, uint256 end) internal pure returns (address) {
        (bool success, address value) = tryParseAddress(input, begin, end);
        if (!success) revert("StringsInvalidAddressFormat");
        return value;
    }

    function tryParseAddress(string memory input) internal pure returns (bool success, address value) {
        return tryParseAddress(input, 0, bytes(input).length);
    }

    function tryParseAddress(
        string memory input,
        uint256 begin,
        uint256 end
    ) internal pure returns (bool success, address value) {
        if (end > bytes(input).length || begin > end) return (false, address(0));

        bytes memory buffer = bytes(input);
        bool hasPrefix = (end > begin + 1) && buffer[begin] == 0x30 && buffer[begin + 1] == 0x78;
        uint256 expectedLength = 40 + (hasPrefix ? 2 : 0);

        if (end - begin == expectedLength) {
            (bool s, uint256 v) = _tryParseHexUintUncheckedBounds(input, begin, end);
            return (s, address(uint160(v)));
        } else {
            return (false, address(0));
        }
    }

    function _tryParseChr(bytes1 chr) private pure returns (uint8) {
        uint8 value = uint8(chr);
        unchecked {
            if (value > 47 && value < 58) value -= 48;
            else if (value > 96 && value < 103) value -= 87;
            else if (value > 64 && value < 71) value -= 55;
            else return type(uint8).max;
        }
        return value;
    }

    function escapeJSON(string memory input) internal pure returns (string memory) {
        bytes memory buffer = bytes(input);
        bytes memory output = new bytes(2 * buffer.length);
        uint256 outputLength = 0;

        for (uint256 i; i < buffer.length; ++i) {
            uint8 charVal = uint8(buffer[i]);
            if (((SPECIAL_CHARS_LOOKUP & (1 << charVal)) != 0)) {
                output[outputLength++] = 0x5c;
                if (charVal == 0x08) output[outputLength++] = 0x62;
                else if (charVal == 0x09) output[outputLength++] = 0x74;
                else if (charVal == 0x0a) output[outputLength++] = 0x6e;
                else if (charVal == 0x0c) output[outputLength++] = 0x66;
                else if (charVal == 0x0d) output[outputLength++] = 0x72;
                else if (charVal == 0x5c) output[outputLength++] = 0x5c;
                else if (charVal == 0x22) {
                    output[outputLength++] = 0x22;
                }
            } else {
                output[outputLength++] = bytes1(charVal);
            }
        }

        bytes memory result = new bytes(outputLength);
        for (uint256 i = 0; i < outputLength; ++i) {
            result[i] = output[i];
        }
        return string(result);
    }
}