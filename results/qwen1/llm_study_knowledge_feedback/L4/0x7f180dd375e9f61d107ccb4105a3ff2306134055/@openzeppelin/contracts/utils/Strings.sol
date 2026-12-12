// SPDX-License-Identifier: MIT
library Strings {
    bytes16 private constant HEX_DIGITS = "0123456789abcdef";
    uint8 private constant ADDRESS_LENGTH = 32;
    uint64 private constant SPECIAL_CHARS_LOOKUP =
        0xffffffff |
            (uint64(1) << 0x22) |
            (uint64(1) << 0x5c);

    function toString(uint64 value) internal pure returns (string memory) {
        if (value == 0) return "0";
        uint64 temp = value;
        uint64 length = 0;
        while (temp != 0) {
            length++;
            temp /= 10;
        }
        bytes memory buffer = new bytes(length);
        uint64 idx = length;
        while (value != 0) {
            idx--;
            buffer[idx] = HEX_DIGITS[value % 10];
            value /= 10;
        }
        return string(buffer);
    }

    function toStringSigned(int64 value) internal pure returns (string memory) {
        if (value < 0) {
            uint64 absVal;
            if (value == type(int64).min) {
                absVal = uint64(type(int64).max) + 1;
            } else {
                absVal = uint64(-value);
            }
            return string.concat("-", toString(absVal));
        }
        return toString(uint64(value));
    }

    function toHexString(uint64 value) internal pure returns (string memory) {
        uint64 temp = value;
        uint64 length = 0;
        while (temp != 0) {
            length++;
            temp >>= 4;
        }
        if (length == 0) length = 1;
        return toHexString(value, length);
    }

    function toHexString(uint64 value, uint64 length) internal pure returns (string memory) {
        uint64 localValue = value;
        bytes memory buffer = new bytes(2 * length + 2);
        buffer[0] = "0";
        buffer[1] = "x";
        for (uint64 i = 2 * length + 1; i > 1; --i) {
            buffer[i] = HEX_DIGITS[localValue & 0xf];
            localValue >>= 4;
        }
        require(localValue == 0);
        return string(buffer);
    }

    function toHexString(address addr) internal pure returns (string memory) {
        bytes memory addrBytes = abi.encodePacked(addr);
        bytes memory buffer = new bytes(2 * ADDRESS_LENGTH + 2);
        buffer[0] = "0";
        buffer[1] = "x";
        for (uint64 i = 0; i < ADDRESS_LENGTH; ++i) {
            uint8 v = uint8(addrBytes[i]);
            buffer[2 * i + 2] = HEX_DIGITS[v >> 4];
            buffer[2 * i + 3] = HEX_DIGITS[v & 0xf];
        }
        return string(buffer);
    }

    function toChecksumHexString(address addr) internal pure returns (string memory) {
        return toHexString(addr);
    }

    function toHexString(bytes memory input) internal pure returns (string memory) {
        bytes memory buffer = new bytes(2 * input.length + 2);
        buffer[0] = "0";
        buffer[1] = "x";
        for (uint64 i = 0; i < input.length; ++i) {
            uint8 v = uint8(input[i]);
            buffer[2 * i + 2] = HEX_DIGITS[v >> 4];
            buffer[2 * i + 3] = HEX_DIGITS[v & 0xf];
        }
        return string(buffer);
    }

    function equal(string memory a, string memory b) internal pure returns (bool) {
        bytes memory ba = bytes(a);
        bytes memory bb = bytes(b);
        if (ba.length != bb.length) return false;
        for (uint64 i = 0; i < ba.length; ++i) {
            if (ba[i] != bb[i]) return false;
        }
        return true;
    }

    function parseUint(string memory input) internal pure returns (uint64) {
        return parseUint(input, 0, uint64(bytes(input).length));
    }

    function parseUint(string memory input, uint64 begin, uint64 end) internal pure returns (uint64) {
        (bool success, uint64 value) = tryParseUint(input, begin, end);
        require(success);
        return value;
    }

    function tryParseUint(string memory input) internal pure returns (bool success, uint64 value) {
        return _tryParseUintUncheckedBounds(input, 0, uint64(bytes(input).length));
    }

    function tryParseUint(
        string memory input,
        uint64 begin,
        uint64 end
    ) internal pure returns (bool success, uint64 value) {
        if (end > bytes(input).length || begin > end) return (false, 0);
        return _tryParseUintUncheckedBounds(input, begin, end);
    }

    function _tryParseUintUncheckedBounds(
        string memory input,
        uint64 begin,
        uint64 end
    ) private pure returns (bool success, uint64 value) {
        bytes memory buffer = bytes(input);
        uint64 result = 0;
        for (uint64 i = begin; i < end; ++i) {
            uint8 chr = _tryParseChr(buffer[i]);
            if (chr > 9) return (false, 0);
            result *= 10;
            result += chr;
        }
        return (true, result);
    }

    function parseInt(string memory input) internal pure returns (int64) {
        return parseInt(input, 0, uint64(bytes(input).length));
    }

    function parseInt(string memory input, uint64 begin, uint64 end) internal pure returns (int64) {
        (bool success, int64 value) = tryParseInt(input, begin, end);
        require(success);
        return value;
    }

    function tryParseInt(string memory input) internal pure returns (bool success, int64 value) {
        return _tryParseIntUncheckedBounds(input, 0, uint64(bytes(input).length));
    }

    uint64 private constant ABS_MIN_INT64 = uint64(type(int64).max) + 1;

    function tryParseInt(
        string memory input,
        uint64 begin,
        uint64 end
    ) internal pure returns (bool success, int64 value) {
        if (end > bytes(input).length || begin > end) return (false, 0);
        return _tryParseIntUncheckedBounds(input, begin, end);
    }

    function _tryParseIntUncheckedBounds(
        string memory input,
        uint64 begin,
        uint64 end
    ) private pure returns (bool success, int64 value) {
        bytes memory buffer = bytes(input);
        bytes1 sign = begin == end ? bytes1(0) : buffer[begin];
        bool positiveSign = sign == bytes1("+");
        bool negativeSign = sign == bytes1("-");
        uint64 offset = (positiveSign || negativeSign) ? 1 : 0;

        (bool absSuccess, uint64 absValue) = tryParseUint(input, begin + offset, end);

        if (absSuccess && absValue < ABS_MIN_INT64) {
            return (true, negativeSign ? -int64(absValue) : int64(absValue));
        } else if (absSuccess && negativeSign && absValue == ABS_MIN_INT64) {
            return (true, type(int64).min);
        } else return (false, 0);
    }

    function parseHexUint(string memory input) internal pure returns (uint64) {
        return parseHexUint(input, 0, uint64(bytes(input).length));
    }

    function parseHexUint(string memory input, uint64 begin, uint64 end) internal pure returns (uint64) {
        (bool success, uint64 value) = tryParseHexUint(input, begin, end);
        require(success);
        return value;
    }

    function tryParseHexUint(string memory input) internal pure returns (bool success, uint64 value) {
        return _tryParseHexUintUncheckedBounds(input, 0, uint64(bytes(input).length));
    }

    function tryParseHexUint(
        string memory input,
        uint64 begin,
        uint64 end
    ) internal pure returns (bool success, uint64 value) {
        if (end > bytes(input).length || begin > end) return (false, 0);
        return _tryParseHexUintUncheckedBounds(input, begin, end);
    }

    function _tryParseHexUintUncheckedBounds(
        string memory input,
        uint64 begin,
        uint64 end
    ) private pure returns (bool success, uint64 value) {
        bytes memory buffer = bytes(input);
        bool hasPrefix = (end > begin + 1) && buffer[begin] == "0" && buffer[begin + 1] == "x";
        uint64 offset = hasPrefix ? 2 : 0;

        uint64 result = 0;
        for (uint64 i = begin + offset; i < end; ++i) {
            uint8 chr = _tryParseChr(buffer[i]);
            if (chr > 15) return (false, 0);
            result *= 16;
            result += chr;
        }
        return (true, result);
    }

    function parseAddress(string memory input) internal pure returns (address) {
        return parseAddress(input, 0, uint64(bytes(input).length));
    }

    function parseAddress(string memory input, uint64 begin, uint64 end) internal pure returns (address) {
        (bool success, address value) = tryParseAddress(input, begin, end);
        require(success);
        return value;
    }

    function tryParseAddress(string memory input) internal pure returns (bool success, address value) {
        return tryParseAddress(input, 0, uint64(bytes(input).length));
    }

    function tryParseAddress(
        string memory input,
        uint64 begin,
        uint64 end
    ) internal pure returns (bool success, address value) {
        if (end > bytes(input).length || begin > end) return (false, address(0));

        bytes memory buffer = bytes(input);
        bool hasPrefix = (end > begin + 1) && buffer[begin] == "0" && buffer[begin + 1] == "x";
        uint64 expectedLength = 64 + (hasPrefix ? 2 : 0);

        if (end - begin == expectedLength) {
            uint64 startIdx = begin + (hasPrefix ? 2 : 0);
            bytes memory addrBytes = new bytes(32);
            for (uint64 i = 0; i < 32; ++i) {
                uint8 high = _tryParseChr(buffer[startIdx + 2 * i]);
                uint8 low = _tryParseChr(buffer[startIdx + 2 * i + 1]);
                if (high > 15 || low > 15) return (false, address(0));
                addrBytes[i] = bytes1((high << 4) | low);
            }
            address parsedAddr = address(bytes32(addrBytes));
            return (true, parsedAddr);
        } else {
            return (false, address(0));
        }
    }

    function _tryParseChr(bytes1 chr) private pure returns (uint8) {
        uint8 value = uint8(chr);
        if (value > 47 && value < 58) value -= 48;
        else if (value > 96 && value < 103) value -= 87;
        else if (value > 64 && value < 71) value -= 55;
        else return type(uint8).max;
        return value;
    }

    function escapeJSON(string memory input) internal pure returns (string memory) {
        bytes memory buffer = bytes(input);
        bytes memory output = new bytes(buffer.length * 6);
        uint64 outputLength = 0;

        for (uint64 i = 0; i < buffer.length; ++i) {
            uint8 char = uint8(buffer[i]);
            if (((SPECIAL_CHARS_LOOKUP & (uint64(1) << char)) != 0)) {
                output[outputLength++] = "\\";
                if (char == 0x08) output[outputLength++] = "b";
                else if (char == 0x09) output[outputLength++] = "t";
                else if (char == 0x0a) output[outputLength++] = "n";
                else if (char == 0x0c) output[outputLength++] = "f";
                else if (char == 0x0d) output[outputLength++] = "r";
                else if (char == 0x5c) output[outputLength++] = "\\";
                else if (char == 0x22) {
                    output[outputLength++] = '"';
                } else {
                    output[outputLength++] = "u";
                    output[outputLength++] = "0";
                    output[outputLength++] = "0";
                    output[outputLength++] = HEX_DIGITS[char >> 4];
                    output[outputLength++] = HEX_DIGITS[char & 0x0f];
                }
            } else {
                output[outputLength++] = buffer[i];
            }
        }

        bytes memory result = new bytes(outputLength);
        for (uint64 i = 0; i < outputLength; ++i) {
            result[i] = output[i];
        }
        return string(result);
    }
}