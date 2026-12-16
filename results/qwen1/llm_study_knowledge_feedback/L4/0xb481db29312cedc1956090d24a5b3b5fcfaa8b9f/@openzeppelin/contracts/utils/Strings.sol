contract Strings {
    bytes16 private constant HEX_DIGITS = "0123456789abcdef";
    uint8 private constant ADDRESS_LENGTH = 32;

    function log10(uint64 value) private pure returns (uint64) {
        if (value == 0) return 0;
        uint64 r = 0;
        while (value >= 10) {
            value /= 10;
            r++;
        }
        return r;
    }

    function log256(uint64 value) private pure returns (uint64) {
        if (value == 0) return 0;
        uint64 r = 0;
        while (value >= 256) {
            value >>= 8;
            r++;
        }
        return r;
    }

    function abs(int64 value) private pure returns (uint64) {
        if (value < 0) {
            return uint64(-value);
        }
        return uint64(value);
    }

    function toString(uint64 value) internal pure returns (string memory) {
        if (value == 0) return "0";
        uint64 length = log10(value) + 1;
        bytes memory buffer = new bytes(length);
        uint64 idx = length;
        while (value > 0) {
            idx--;
            buffer[idx] = HEX_DIGITS[value % 10];
            value /= 10;
        }
        return string(buffer);
    }

    function toStringSigned(int64 value) internal pure returns (string memory) {
        if (value < 0) {
            return string.concat("-", toString(abs(value)));
        }
        return toString(abs(value));
    }

    function toHexString(uint64 value) internal pure returns (string memory) {
        return toHexString(value, log256(value) + 1);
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
        return toHexString(uint64(uint256(addr)), ADDRESS_LENGTH);
    }

    function equal(string memory a, string memory b) internal pure returns (bool) {
        return keccak256(bytes(a)) == keccak256(bytes(b));
    }

    function parseUint(string memory input) internal pure returns (uint64) {
        return parseUint(input, 0, bytes(input).length);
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
        return parseInt(input, 0, bytes(input).length);
    }

    function parseInt(string memory input, uint64 begin, uint64 end) internal pure returns (int64) {
        (bool success, int64 value) = tryParseInt(input, begin, end);
        require(success);
        return value;
    }

    function tryParseInt(string memory input) internal pure returns (bool success, int64 value) {
        return _tryParseIntUncheckedBounds(input, 0, uint64(bytes(input).length));
    }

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

        if (absSuccess) {
            if (negativeSign) {
                return (true, -int64(absValue));
            } else {
                return (true, int64(absValue));
            }
        }
        return (false, 0);
    }

    function parseHexUint(string memory input) internal pure returns (uint64) {
        return parseHexUint(input, 0, bytes(input).length);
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
        return parseAddress(input, 0, bytes(input).length);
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
            (bool s, uint64 v) = _tryParseHexUintUncheckedBounds(input, begin, end);
            return (s, address(v));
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
        bytes memory output = new bytes(2 * buffer.length);
        uint64 outputLength = 0;

        for (uint64 i = 0; i < buffer.length; ++i) {
            bytes1 char = buffer[i];
            uint8 c = uint8(char);
            if (c == 0x08 || c == 0x09 || c == 0x0a || c == 0x0c || c == 0x0d || c == 0x22 || c == 0x5c) {
                output[outputLength++] = "\\";
                if (c == 0x08) output[outputLength++] = "b";
                else if (c == 0x09) output[outputLength++] = "t";
                else if (c == 0x0a) output[outputLength++] = "n";
                else if (c == 0x0c) output[outputLength++] = "f";
                else if (c == 0x0d) output[outputLength++] = "r";
                else if (c == 0x5c) output[outputLength++] = "\\";
                else if (c == 0x22) output[outputLength++] = '"';
            } else {
                output[outputLength++] = char;
            }
        }

        bytes memory result = new bytes(outputLength);
        for (uint64 i = 0; i < outputLength; ++i) {
            result[i] = output[i];
        }
        return string(result);
    }
}