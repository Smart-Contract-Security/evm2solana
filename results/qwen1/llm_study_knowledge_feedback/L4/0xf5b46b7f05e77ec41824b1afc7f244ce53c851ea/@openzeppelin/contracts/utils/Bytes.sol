library Bytes {
    function indexOf(bytes memory buffer, bytes1 s) internal pure returns (uint64) {
        return indexOf(buffer, s, 0);
    }

    function indexOf(bytes memory buffer, bytes1 s, uint64 pos) internal pure returns (uint64) {
        uint64 length = uint64(buffer.length);
        for (uint64 i = pos; i < length; ++i) {
            if (buffer[i] == s) {
                return i;
            }
        }
        return type(uint64).max;
    }

    function lastIndexOf(bytes memory buffer, bytes1 s) internal pure returns (uint64) {
        return lastIndexOf(buffer, s, type(uint64).max);
    }

    function lastIndexOf(bytes memory buffer, bytes1 s, uint64 pos) internal pure returns (uint64) {
        uint64 length = uint64(buffer.length);
        uint64 start = pos + 1;
        if (start > length || pos == type(uint64).max) {
            start = length;
        }
        for (uint64 i = start; i > 0; --i) {
            if (buffer[i - 1] == s) {
                return i - 1;
            }
        }
        return type(uint64).max;
    }

    function slice(bytes memory buffer, uint64 start) internal pure returns (bytes memory) {
        return slice(buffer, start, uint64(buffer.length));
    }

    function slice(bytes memory buffer, uint64 start, uint64 end) internal pure returns (bytes memory) {
        uint64 length = uint64(buffer.length);
        if (end > length) end = length;
        if (start > end) start = end;

        bytes memory result = new bytes(end - start);
        for (uint64 i = 0; i < end - start; ++i) {
            result[i] = buffer[start + i];
        }
        return result;
    }

    function splice(bytes memory buffer, uint64 start) internal pure returns (bytes memory) {
        return splice(buffer, start, uint64(buffer.length));
    }

    function splice(bytes memory buffer, uint64 start, uint64 end) internal pure returns (bytes memory) {
        uint64 length = uint64(buffer.length);
        if (end > length) end = length;
        if (start > end) start = end;

        uint64 newLen = end - start;
        bytes memory result = new bytes(newLen);
        for (uint64 i = 0; i < newLen; ++i) {
            result[i] = buffer[start + i];
        }
        return result;
    }

    function replace(bytes memory buffer, uint64 pos, bytes memory replacement) internal pure returns (bytes memory) {
        return replace(buffer, pos, replacement, 0, uint64(replacement.length));
    }

    function replace(
        bytes memory buffer,
        uint64 pos,
        bytes memory replacement,
        uint64 offset,
        uint64 length
    ) internal pure returns (bytes memory) {
        uint64 bufLen = uint64(buffer.length);
        uint64 repLen = uint64(replacement.length);

        if (pos > bufLen) pos = bufLen;
        if (offset > repLen) offset = repLen;

        uint64 maxFromRep = repLen - offset;
        uint64 maxFromBuf = bufLen - pos;
        if (length > maxFromRep) length = maxFromRep;
        if (length > maxFromBuf) length = maxFromBuf;

        for (uint64 i = 0; i < length; ++i) {
            buffer[pos + i] = replacement[offset + i];
        }
        return buffer;
    }

    function concat(bytes[] memory buffers) internal pure returns (bytes memory) {
        uint64 totalLength = 0;
        for (uint64 i = 0; i < buffers.length; ++i) {
            totalLength += uint64(buffers[i].length);
        }

        bytes memory result = new bytes(totalLength);

        uint64 offset = 0;
        for (uint64 i = 0; i < buffers.length; ++i) {
            bytes memory input = buffers[i];
            for (uint64 j = 0; j < input.length; ++j) {
                result[offset + j] = input[j];
            }
            offset += uint64(input.length);
        }

        return result;
    }

    function toNibbles(bytes memory input) internal pure returns (bytes memory output) {
        uint64 length = uint64(input.length);
        output = new bytes(length * 2);
        for (uint64 i = 0; i < length; ++i) {
            uint8 b = uint8(input[i]);
            output[i * 2] = bytes1(b >> 4);
            output[i * 2 + 1] = bytes1(b & 0x0f);
        }
    }

    function equal(bytes memory a, bytes memory b) internal pure returns (bool) {
        if (a.length != b.length) return false;
        for (uint64 i = 0; i < a.length; ++i) {
            if (a[i] != b[i]) return false;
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

    function clz(bytes memory buffer) internal pure returns (uint64) {
        for (uint64 i = 0; i < buffer.length; ++i) {
            uint8 b = uint8(buffer[i]);
            if (b != 0) {
                uint64 leading = 0;
                if (b & 0xF0 == 0) { leading += 4; b <<= 4; }
                if (b & 0xC0 == 0) { leading += 2; b <<= 2; }
                if (b & 0x80 == 0) { leading += 1; }
                return 8 * i + leading;
            }
        }
        return 8 * uint64(buffer.length);
    }
}