library Bytes {
    function indexOf(bytes memory buffer, bytes1 s) internal pure returns (uint256) {
        return indexOf(buffer, s, 0);
    }

    function indexOf(bytes memory buffer, bytes1 s, uint256 pos) internal pure returns (uint256) {
        uint256 length = buffer.length;
        for (uint256 i = pos; i < length; ++i) {
            if (bytes1(_unsafeReadBytesOffset(buffer, i)) == s) {
                return i;
            }
        }
        return type(uint256).max;
    }

    function lastIndexOf(bytes memory buffer, bytes1 s) internal pure returns (uint256) {
        return lastIndexOf(buffer, s, type(uint256).max);
    }

    function lastIndexOf(bytes memory buffer, bytes1 s, uint256 pos) internal pure returns (uint256) {
        unchecked {
            uint256 length = buffer.length;
            uint256 start = pos + 1;
            if (start > length) {
                start = length;
            }
            for (uint256 i = start; i > 0; --i) {
                if (bytes1(_unsafeReadBytesOffset(buffer, i - 1)) == s) {
                    return i - 1;
                }
            }
            return type(uint256).max;
        }
    }

    function slice(bytes memory buffer, uint256 start) internal pure returns (bytes memory) {
        return slice(buffer, start, buffer.length);
    }

    function slice(bytes memory buffer, uint256 start, uint256 end) internal pure returns (bytes memory) {
        if (end > buffer.length) {
            end = buffer.length;
        }
        if (start > end) {
            start = end;
        }

        bytes memory result = new bytes(end - start);
        for (uint256 i = 0; i < end - start; ++i) {
            result[i] = buffer[start + i];
        }

        return result;
    }

    function splice(bytes memory buffer, uint256 start) internal pure returns (bytes memory) {
        return splice(buffer, start, buffer.length);
    }

    function splice(bytes memory buffer, uint256 start, uint256 end) internal pure returns (bytes memory) {
        if (end > buffer.length) {
            end = buffer.length;
        }
        if (start > end) {
            start = end;
        }

        uint256 newLength = end - start;
        for (uint256 i = 0; i < newLength; ++i) {
            buffer[i] = buffer[start + i];
        }
        
        bytes memory result = new bytes(newLength);
        for (uint256 i = 0; i < newLength; ++i) {
            result[i] = buffer[i];
        }

        return result;
    }

    function replace(bytes memory buffer, uint256 pos, bytes memory replacement) internal pure returns (bytes memory) {
        return replace(buffer, pos, replacement, 0, replacement.length);
    }

    function replace(
        bytes memory buffer,
        uint256 pos,
        bytes memory replacement,
        uint256 offset,
        uint256 length
    ) internal pure returns (bytes memory) {
        if (pos > buffer.length) {
            pos = buffer.length;
        }
        if (offset > replacement.length) {
            offset = replacement.length;
        }
        
        uint256 maxLength = replacement.length - offset;
        if (buffer.length - pos < maxLength) {
            maxLength = buffer.length - pos;
        }
        if (length > maxLength) {
            length = maxLength;
        }

        for (uint256 i = 0; i < length; ++i) {
            buffer[pos + i] = replacement[offset + i];
        }

        return buffer;
    }

    function concat(bytes[] memory buffers) internal pure returns (bytes memory) {
        uint256 length = 0;
        for (uint256 i = 0; i < buffers.length; ++i) {
            length += buffers[i].length;
        }

        bytes memory result = new bytes(length);

        uint256 offset = 0;
        for (uint256 i = 0; i < buffers.length; ++i) {
            bytes memory input = buffers[i];
            for (uint256 j = 0; j < input.length; ++j) {
                result[offset + j] = input[j];
            }
            offset += input.length;
        }

        return result;
    }

    function toNibbles(bytes memory input) internal pure returns (bytes memory output) {
        output = new bytes(input.length * 2);
        for (uint256 i = 0; i < input.length; ++i) {
            output[i * 2] = bytes1(uint8(input[i]) >> 4);
            output[i * 2 + 1] = bytes1(uint8(input[i]) & 0x0f);
        }
    }

    function equal(bytes memory a, bytes memory b) internal pure returns (bool) {
        if (a.length != b.length) {
            return false;
        }
        for (uint256 i = 0; i < a.length; ++i) {
            if (a[i] != b[i]) {
                return false;
            }
        }
        return true;
    }

    function reverseBytes32(bytes32 value) internal pure returns (bytes32) {
        value = ((value >> 8) & 0x00FF00FF00FF00FF00FF00FF00FF00FF00FF00FF00FF00FF00FF00FF00FF00FF) |
            ((value & 0x00FF00FF00FF00FF00FF00FF00FF00FF00FF00FF00FF00FF00FF00FF00FF00FF) << 8);
        value = ((value >> 16) & 0x0000FFFF0000FFFF0000FFFF0000FFFF0000FFFF0000FFFF0000FFFF0000FFFF) |
            ((value & 0x0000FFFF0000FFFF0000FFFF0000FFFF0000FFFF0000FFFF0000FFFF0000FFFF) << 16);
        value = ((value >> 32) & 0x00000000FFFFFFFF00000000FFFFFFFF00000000FFFFFFFF00000000FFFFFFFF) |
            ((value & 0x00000000FFFFFFFF00000000FFFFFFFF00000000FFFFFFFF00000000FFFFFFFF) << 32);
        value = ((value >> 64) & 0x0000000000000000FFFFFFFFFFFFFFFF0000000000000000FFFFFFFFFFFFFFFF) |
            ((value & 0x0000000000000000FFFFFFFFFFFFFFFF0000000000000000FFFFFFFFFFFFFFFF) << 64);
        return (value >> 128) | (value << 128);
    }

    function reverseBytes16(bytes16 value) internal pure returns (bytes16) {
        value = ((value & 0xFF00FF00FF00FF00FF00FF00FF00FF00) >> 8) |
            ((value & 0x00FF00FF00FF00FF00FF00FF00FF00FF) << 8);
        value = ((value & 0xFFFF0000FFFF0000FFFF0000FFFF0000) >> 16) |
            ((value & 0x0000FFFF0000FFFF0000FFFF0000FFFF) << 16);
        value = ((value & 0xFFFFFFFF00000000FFFFFFFF00000000) >> 32) |
            ((value & 0x00000000FFFFFFFF00000000FFFFFFFF) << 32);
        return (value >> 64) | (value << 64);
    }

    function reverseBytes8(bytes8 value) internal pure returns (bytes8) {
        value = ((value & 0xFF00FF00FF00FF00) >> 8) | ((value & 0x00FF00FF00FF00FF) << 8);
        value = ((value & 0xFFFF0000FFFF0000) >> 16) | ((value & 0x0000FFFF0000FFFF) << 16);
        return (value >> 32) | (value << 32);
    }

    function reverseBytes4(bytes4 value) internal pure returns (bytes4) {
        value = ((value & 0xFF00FF00) >> 8) | ((value & 0x00FF00FF) << 8);
        return (value >> 16) | (value << 16);
    }

    function reverseBytes2(bytes2 value) internal pure returns (bytes2) {
        return (value >> 8) | (value << 8);
    }

    function clz(bytes memory buffer) internal pure returns (uint256) {
        for (uint256 i = 0; i < buffer.length; i += 0x20) {
            bytes32 chunk = _unsafeReadBytesOffset(buffer, i);
            if (chunk != bytes32(0)) {
                uint256 bitCount = 0;
                uint256 value = uint256(chunk);
                while ((value & 0x8000000000000000000000000000000000000000000000000000000000000000) == 0 && bitCount < 256) {
                    value = value << 1;
                    bitCount++;
                }
                uint256 result = 8 * i + bitCount;
                if (result > 8 * buffer.length) {
                    return 8 * buffer.length;
                }
                return result;
            }
        }
        return 8 * buffer.length;
    }

    function _unsafeReadBytesOffset(bytes memory buffer, uint256 offset) private pure returns (bytes32 value) {
        bytes memory temp = new bytes(32);
        for (uint256 i = 0; i < 32 && offset + i < buffer.length; ++i) {
            temp[i] = buffer[offset + i];
        }
        value = bytes32(0);
        for (uint256 i = 0; i < 32; ++i) {
            value = value | (bytes32(uint256(uint8(temp[i])) << (8 * (31 - i))));
        }
    }
}