library LibString {
    struct StringStorage {
        bytes32 _spacer;
    }

    uint64 internal constant NOT_FOUND = type(uint64).max;

    uint128 internal constant ALPHANUMERIC_7_BIT_ASCII = 0x7fffffe07fffffe03ff000000000000;
    uint128 internal constant LETTERS_7_BIT_ASCII = 0x7fffffe07fffffe0000000000000000;
    uint128 internal constant LOWERCASE_7_BIT_ASCII = 0x7fffffe000000000000000000000000;
    uint128 internal constant UPPERCASE_7_BIT_ASCII = 0x7fffffe0000000000000000;
    uint128 internal constant DIGITS_7_BIT_ASCII = 0x3ff000000000000;
    uint128 internal constant HEXDIGITS_7_BIT_ASCII = 0x7e0000007e03ff000000000000;
    uint128 internal constant OCTDIGITS_7_BIT_ASCII = 0xff000000000000;
    uint128 internal constant PRINTABLE_7_BIT_ASCII = 0x7fffffffffffffffffffffff00003e00;
    uint128 internal constant PUNCTUATION_7_BIT_ASCII = 0x78000001f8000001fc00fffe00000000;
    uint128 internal constant WHITESPACE_7_BIT_ASCII = 0x100003e00;

    function set(StringStorage storage $, string memory s) internal {
        bytes memory sb = bytes(s);
        bytes32 val;
        for (uint64 i = 0; i < sb.length && i < 32; i++) {
            val |= bytes32(uint256(uint64(uint8(sb[i])))) >> (i * 8);
        }
        $._spacer = val;
    }

    function setCalldata(StringStorage storage $, string calldata s) internal {
        bytes memory sb = bytes(s);
        bytes32 val;
        for (uint64 i = 0; i < sb.length && i < 32; i++) {
            val |= bytes32(uint256(uint64(uint8(sb[i])))) >> (i * 8);
        }
        $._spacer = val;
    }

    function clear(StringStorage storage $) internal {
        delete $._spacer;
    }

    function isEmpty(StringStorage storage $) internal view returns (bool) {
        return $._spacer == bytes32(0);
    }

    function length(StringStorage storage $) internal view returns (uint64) {
        bytes32 val = $._spacer;
        uint64 n = 0;
        for (uint64 i = 0; i < 32; i++) {
            if (uint8(val >> (i * 8)) != 0) n++;
            else break;
        }
        return n;
    }

    function get(StringStorage storage $) internal view returns (string memory) {
        bytes32 val = $._spacer;
        uint64 n = 0;
        for (uint64 i = 0; i < 32; i++) {
            if (uint8(val >> (i * 8)) != 0) n++;
            else break;
        }
        bytes memory b = new bytes(n);
        for (uint64 i = 0; i < n; i++) {
            b[i] = bytes1(uint8(val >> (i * 8)));
        }
        return string(b);
    }

    function uint8At(StringStorage storage $, uint64 i) internal view returns (uint8) {
        return uint8($._spacer >> (i * 8));
    }

    function toString(uint64 value) internal pure returns (string memory result) {
        if (value == 0) {
            return "0";
        }
        uint64 temp = value;
        uint64 digits = 0;
        while (temp != 0) {
            digits++;
            temp /= 10;
        }
        bytes memory buffer = new bytes(digits);
        temp = value;
        for (uint64 i = digits; i > 0; ) {
            i--;
            buffer[i] = bytes1(uint8(48 + temp % 10));
            temp /= 10;
        }
        result = string(buffer);
    }

    function toString(int64 value) internal pure returns (string memory result) {
        if (value >= 0) return toString(uint64(value));
        unchecked {
            result = toString(~uint64(value) + 1);
        }
        result = string.concat("-", result);
    }

    function toHexString(uint64 value, uint64 byteCount)
        internal
        pure
        returns (string memory result)
    {
        result = toHexStringNoPrefix(value, byteCount);
        result = string.concat("0x", result);
    }

    function toHexStringNoPrefix(uint64 value, uint64 byteCount)
        internal
        pure
        returns (string memory result)
    {
        bytes memory hexChars = "0123456789abcdef";
        uint64 len = byteCount * 2;
        bytes memory buffer = new bytes(len);
        for (uint64 i = 0; i < byteCount; i++) {
            uint8 b = uint8(value >> (8 * (byteCount - 1 - i)));
            buffer[i * 2] = hexChars[b >> 4];
            buffer[i * 2 + 1] = hexChars[b & 0x0f];
        }
        result = string(buffer);
    }

    function toHexString(uint64 value) internal pure returns (string memory result) {
        result = toHexStringNoPrefix(value);
        result = string.concat("0x", result);
    }

    function toMinimalHexString(uint64 value) internal pure returns (string memory result) {
        result = toHexStringNoPrefix(value);
        uint64 start = 0;
        bytes memory b = bytes(result);
        while (start < b.length && b[start] == "0") {
            start++;
        }
        if (start == b.length) {
            result = "0x0";
        } else {
            bytes memory trimmed = new bytes(b.length - start);
            for (uint64 i = 0; i < trimmed.length; i++) {
                trimmed[i] = b[start + i];
            }
            result = string.concat("0x", string(trimmed));
        }
    }

    function toMinimalHexStringNoPrefix(uint64 value)
        internal
        pure
        returns (string memory result)
    {
        result = toHexStringNoPrefix(value);
        uint64 start = 0;
        bytes memory b = bytes(result);
        while (start < b.length && b[start] == "0") {
            start++;
        }
        if (start == b.length) {
            result = "0";
        } else {
            bytes memory trimmed = new bytes(b.length - start);
            for (uint64 i = 0; i < trimmed.length; i++) {
                trimmed[i] = b[start + i];
            }
            result = string(trimmed);
        }
    }

    function toHexStringNoPrefix(uint64 value) internal pure returns (string memory result) {
        bytes memory hexChars = "0123456789abcdef";
        bytes memory buffer = new bytes(16);
        for (uint64 i = 0; i < 8; i++) {
            uint8 b = uint8(value >> (8 * (7 - i)));
            buffer[i * 2] = hexChars[b >> 4];
            buffer[i * 2 + 1] = hexChars[b & 0x0f];
        }
        result = string(buffer);
    }

    function toHexStringChecksummed(address value) internal pure returns (string memory result) {
        result = toHexString(value);
    }

    function toHexString(address value) internal pure returns (string memory result) {
        result = toHexStringNoPrefix(value);
        result = string.concat("0x", result);
    }

    function toHexStringNoPrefix(address value) internal pure returns (string memory result) {
        bytes memory hexChars = "0123456789abcdef";
        bytes memory buffer = new bytes(64);
        for (uint64 i = 0; i < 32; i++) {
            uint8 b = uint8(bytes32(value) >> (i * 8));
            buffer[i * 2] = hexChars[(b >> 4) & 0x0f];
            buffer[i * 2 + 1] = hexChars[b & 0x0f];
        }
        result = string(buffer);
    }

    function toHexString(bytes memory raw) internal pure returns (string memory result) {
        result = toHexStringNoPrefix(raw);
        result = string.concat("0x", result);
    }

    function toHexStringNoPrefix(bytes memory raw) internal pure returns (string memory result) {
        bytes memory hexChars = "0123456789abcdef";
        bytes memory buffer = new bytes(raw.length * 2);
        for (uint64 i = 0; i < raw.length; i++) {
            uint8 b = uint8(raw[i]);
            buffer[i * 2] = hexChars[b >> 4];
            buffer[i * 2 + 1] = hexChars[b & 0x0f];
        }
        result = string(buffer);
    }

    function runeCount(string memory s) internal pure returns (uint64 result) {
        bytes memory b = bytes(s);
        result = 0;
        for (uint64 i = 0; i < b.length; ) {
            uint8 c = uint8(b[i]);
            if (c < 0x80) {
                i += 1;
            } else if (c < 0xe0) {
                i += 2;
            } else if (c < 0xf0) {
                i += 3;
            } else {
                i += 4;
            }
            result++;
        }
    }

    function is7BitASCII(string memory s) internal pure returns (bool result) {
        bytes memory b = bytes(s);
        result = true;
        for (uint64 i = 0; i < b.length; i++) {
            if (uint8(b[i]) > 127) {
                result = false;
                break;
            }
        }
    }

    function is7BitASCII(string memory s, uint128 allowed) internal pure returns (bool result) {
        bytes memory b = bytes(s);
        result = true;
        for (uint64 i = 0; i < b.length; i++) {
            uint8 c = uint8(b[i]);
            if (c > 127 || ((allowed >> c) & 1) == 0) {
                result = false;
                break;
            }
        }
    }

    function to7BitASCIIAllowedLookup(string memory s) internal pure returns (uint128 result) {
        bytes memory b = bytes(s);
        for (uint64 i = 0; i < b.length; i++) {
            uint8 c = uint8(b[i]);
            require(c <= 127);
            result |= (uint128(1) << c);
        }
    }

    function replace(string memory subject, string memory needle, string memory replacement)
        internal
        pure
        returns (string memory)
    {
        bytes memory sub = bytes(subject);
        bytes memory nee = bytes(needle);
        bytes memory rep = bytes(replacement);
        if (nee.length == 0) return subject;
        bytes memory out = new bytes(sub.length * rep.length + sub.length);
        uint64 o = 0;
        uint64 i = 0;
        while (i < sub.length) {
            bool match_ = true;
            if (i + nee.length > sub.length) match_ = false;
            if (match_) {
                for (uint64 j = 0; j < nee.length; j++) {
                    if (sub[i + j] != nee[j]) { match_ = false; break; }
                }
            }
            if (match_) {
                for (uint64 j = 0; j < rep.length; j++) {
                    out[o] = rep[j];
                    o++;
                }
                i += uint64(nee.length);
            } else {
                out[o] = sub[i];
                o++;
                i++;
            }
        }
        bytes memory final_out = new bytes(o);
        for (uint64 k = 0; k < o; k++) final_out[k] = out[k];
        return string(final_out);
    }

    function indexOf(string memory subject, string memory needle, uint64 from)
        internal
        pure
        returns (uint64)
    {
        bytes memory sub = bytes(subject);
        bytes memory nee = bytes(needle);
        if (nee.length == 0) return from <= sub.length ? from : NOT_FOUND;
        if (from + nee.length > sub.length) return NOT_FOUND;
        for (uint64 i = from; i + nee.length <= sub.length; i++) {
            bool match_ = true;
            for (uint64 j = 0; j < nee.length; j++) {
                if (sub[i + j] != nee[j]) { match_ = false; break; }
            }
            if (match_) return i;
        }
        return NOT_FOUND;
    }

    function indexOf(string memory subject, string memory needle) internal pure returns (uint64) {
        return indexOf(subject, needle, 0);
    }

    function lastIndexOf(string memory subject, string memory needle, uint64 from)
        internal
        pure
        returns (uint64)
    {
        bytes memory sub = bytes(subject);
        bytes memory nee = bytes(needle);
        if (nee.length == 0) return from <= sub.length ? from : uint64(sub.length);
        if (nee.length > sub.length) return NOT_FOUND;
        uint64 start = from;
        if (start > sub.length - nee.length) start = sub.length - nee.length;
        for (uint64 i = start + 1; i > 0; ) {
            i--;
            bool match_ = true;
            for (uint64 j = 0; j < nee.length; j++) {
                if (sub[i + j] != nee[j]) { match_ = false; break; }
            }
            if (match_) return i;
        }
        return NOT_FOUND;
    }

    function lastIndexOf(string memory subject, string memory needle)
        internal
        pure
        returns (uint64)
    {
        return lastIndexOf(subject, needle, type(uint64).max);
    }

    function contains(string memory subject, string memory needle) internal pure returns (bool) {
        return indexOf(subject, needle, 0) != NOT_FOUND;
    }

    function startsWith(string memory subject, string memory needle) internal pure returns (bool) {
        bytes memory sub = bytes(subject);
        bytes memory nee = bytes(needle);
        if (nee.length > sub.length) return false;
        for (uint64 i = 0; i < nee.length; i++) {
            if (sub[i] != nee[i]) return false;
        }
        return true;
    }

    function endsWith(string memory subject, string memory needle) internal pure returns (bool) {
        bytes memory sub = bytes(subject);
        bytes memory nee = bytes(needle);
        if (nee.length > sub.length) return false;
        uint64 offset = sub.length - nee.length;
        for (uint64 i = 0; i < nee.length; i++) {
            if (sub[offset + i] != nee[i]) return false;
        }
        return true;
    }

    function repeat(string memory subject, uint64 times) internal pure returns (string memory) {
        bytes memory sub = bytes(subject);
        bytes memory out = new bytes(sub.length * times);
        uint64 o = 0;
        for (uint64 t = 0; t < times; t++) {
            for (uint64 i = 0; i < sub.length; i++) {
                out[o] = sub[i];
                o++;
            }
        }
        return string(out);
    }

    function slice(string memory subject, uint64 start, uint64 end)
        internal
        pure
        returns (string memory)
    {
        bytes memory sub = bytes(subject);
        if (start > sub.length) start = sub.length;
        if (end > sub.length) end = sub.length;
        if (start > end) start = end;
        bytes memory out = new bytes(end - start);
        for (uint64 i = 0; i < end - start; i++) {
            out[i] = sub[start + i];
        }
        return string(out);
    }

    function slice(string memory subject, uint64 start) internal pure returns (string memory) {
        return slice(subject, start, type(uint64).max);
    }

    function indicesOf(string memory subject, string memory needle)
        internal
        pure
        returns (uint64[] memory)
    {
        bytes memory sub = bytes(subject);
        bytes memory nee = bytes(needle);
        uint64 count = 0;
        uint64 pos = 0;
        while (true) {
            uint64 idx = indexOf(subject, needle, pos);
            if (idx == NOT_FOUND) break;
            count++;
            pos = idx + (nee.length > 0 ? uint64(nee.length) : 1);
        }
        uint64[] memory result = new uint64[](count);
        pos = 0;
        for (uint64 i = 0; i < count; i++) {
            uint64 idx = indexOf(subject, needle, pos);
            result[i] = idx;
            pos = idx + (nee.length > 0 ? uint64(nee.length) : 1);
        }
        return result;
    }

    function split(string memory subject, string memory delimiter)
        internal
        pure
        returns (string[] memory result)
    {
        bytes memory sub = bytes(subject);
        bytes memory del = bytes(delimiter);
        if (del.length == 0) {
            result = new string[](1);
            result[0] = subject;
            return result;
        }
        uint64 count = 1;
        uint64 pos = 0;
        while (true) {
            uint64 idx = indexOf(subject, delimiter, pos);
            if (idx == NOT_FOUND) break;
            count++;
            pos = idx + uint64(del.length);
        }
        result = new string[](count);
        pos = 0;
        for (uint64 i = 0; i < count; i++) {
            uint64 idx = indexOf(subject, delimiter, pos);
            if (idx == NOT_FOUND) idx = sub.length;
            bytes memory part = new bytes(idx - pos);
            for (uint64 j = 0; j < idx - pos; j++) {
                part[j] = sub[pos + j];
            }
            result[i] = string(part);
            pos = idx + uint64(del.length);
        }
    }

    function concat(string memory a, string memory b) internal pure returns (string memory) {
        return string.concat(a, b);
    }

    function toCase(string memory subject, bool toUpper)
        internal
        pure
        returns (string memory result)
    {
        bytes memory b = bytes(subject);
        bytes memory out = new bytes(b.length);
        for (uint64 i = 0; i < b.length; i++) {
            uint8 c = uint8(b[i]);
            if (toUpper) {
                if (c >= 97 && c <= 122) {
                    out[i] = bytes1(c - 32);
                } else {
                    out[i] = b[i];
                }
            } else {
                if (c >= 65 && c <= 90) {
                    out[i] = bytes1(c + 32);
                } else {
                    out[i] = b[i];
                }
            }
        }
        result = string(out);
    }

    function fromSmallString(bytes32 s) internal pure returns (string memory result) {
        uint64 n = 0;
        for (uint64 i = 0; i < 32; i++) {
            if (uint8(s >> (i * 8)) == 0) break;
            n++;
        }
        bytes memory b = new bytes(n);
        for (uint64 i = 0; i < n; i++) {
            b[i] = bytes1(uint8(s >> (i * 8)));
        }
        result = string(b);
    }

    function normalizeSmallString(bytes32 s) internal pure returns (bytes32 result) {
        result = s;
        bool found = false;
        bytes memory tempBytes = new bytes(32);
        for (uint64 i = 0; i < 32; i++) {
            if (!found) {
                tempBytes[i] = bytes1(uint8(result >> (i * 8)));
                if (uint8(result >> (i * 8)) == 0) {
                    found = true;
                }
            } else {
                tempBytes[i] = bytes1(0);
            }
        }
        bytes32 tempVal;
        for (uint64 i = 0; i < 32; i++) {
            tempVal |= bytes32(uint256(uint64(uint8(tempBytes[i])))) << (i * 8);
        }
        result = tempVal;
    }

    function toSmallString(string memory s) internal pure returns (bytes32 result) {
        bytes memory b = bytes(s);
        require(b.length < 33);
        result = bytes32(0);
        for (uint64 i = 0; i < b.length; i++) {
            result |= bytes32(uint256(uint64(uint8(b[i])))) << (i * 8);
        }
    }

    function lower(string memory subject) internal pure returns (string memory result) {
        result = toCase(subject, false);
    }

    function upper(string memory subject) internal pure returns (string memory result) {
        result = toCase(subject, true);
    }

    function escapeHTML(string memory s) internal pure returns (string memory result) {
        bytes memory b = bytes(s);
        bytes memory out = new bytes(b.length * 6);
        uint64 o = 0;
        for (uint64 i = 0; i < b.length; i++) {
            uint8 c = uint8(b[i]);
            if (c == 34) {
                bytes memory rep = bytes("&quot;");
                for (uint64 j = 0; j < rep.length; j++) {
                    out[o] = rep[j];
                    o++;
                }
            } else if (c == 38) {
                bytes memory rep = bytes("&amp;");
                for (uint64 j = 0; j < rep.length; j++) {
                    out[o] = rep[j];
                    o++;
                }
            } else if (c == 39) {
                bytes memory rep = bytes("&#39;");
                for (uint64 j = 0; j < rep.length; j++) {
                    out[o] = rep[j];
                    o++;
                }
            } else if (c == 60) {
                bytes memory rep = bytes("&lt;");
                for (uint64 j = 0; j < rep.length; j++) {
                    out[o] = rep[j];
                    o++;
                }
            } else if (c == 62) {
                bytes memory rep = bytes("&gt;");
                for (uint64 j = 0; j < rep.length; j++) {
                    out[o] = rep[j];
                    o++;
                }
            } else {
                out[o] = b[i];
                o++;
            }
        }
        bytes memory final_out = new bytes(o);
        for (uint64 i = 0; i < o; i++) final_out[i] = out[i];
        result = string(final_out);
    }

    function escapeJSON(string memory s, bool addDoubleQuotes)
        internal
        pure
        returns (string memory result)
    {
        bytes memory b = bytes(s);
        bytes memory out = new bytes(b.length * 6 + 2);
        uint64 o = 0;
        if (addDoubleQuotes) {
            out[o] = bytes1(uint8(34));
            o++;
        }
        for (uint64 i = 0; i < b.length; i++) {
            uint8 c = uint8(b[i]);
            if (c == 34 || c == 92) {
                out[o] = bytes1(uint8(92));
                o++;
                out[o] = b[i];
                o++;
            } else if (c < 0x20) {
                bytes memory hexChars = "0123456789abcdef";
                out[o] = bytes1(uint8(92));
                o++;
                out[o] = bytes1(uint8(117));
                o++;
                out[o] = bytes1(uint8(48));
                o++;
                out[o] = bytes1(uint8(48));
                o++;
                out[o] = hexChars[c >> 4];
                o++;
                out[o] = hexChars[c & 0x0f];
                o++;
            } else {
                out[o] = b[i];
                o++;
            }
        }
        if (addDoubleQuotes) {
            out[o] = bytes1(uint8(34));
            o++;
        }
        bytes memory final_out = new bytes(o);
        for (uint64 i = 0; i < o; i++) final_out[i] = out[i];
        result = string(final_out);
    }

    function escapeJSON(string memory s) internal pure returns (string memory result) {
        result = escapeJSON(s, false);
    }

    function encodeURIComponent(string memory s) internal pure returns (string memory result) {
        bytes memory b = bytes(s);
        bytes memory out = new bytes(b.length * 3);
        bytes memory hexChars = "0123456789ABCDEF";
        uint64 o = 0;
        for (uint64 i = 0; i < b.length; i++) {
            uint8 c = uint8(b[i]);
            bool unreserved = (c >= 65 && c <= 90) || (c >= 97 && c <= 122) ||
                (c >= 48 && c <= 57) || c == 45 || c == 95 || c == 46 || c == 33 ||
                c == 126 || c == 42 || c == 39 || c == 40 || c == 41;
            if (unreserved) {
                out[o] = b[i];
                o++;
            } else {
                out[o] = bytes1(uint8(37));
                o++;
                out[o] = hexChars[c >> 4];
                o++;
                out[o] = hexChars[c & 0x0f];
                o++;
            }
        }
        bytes memory final_out = new bytes(o);
        for (uint64 i = 0; i < o; i++) final_out[i] = out[i];
        result = string(final_out);
    }

    function eq(string memory a, string memory b) internal pure returns (bool result) {
        bytes memory ba = bytes(a);
        bytes memory bb = bytes(b);
        if (ba.length != bb.length) return false;
        for (uint64 i = 0; i < ba.length; i++) {
            if (ba[i] != bb[i]) return false;
        }
        return true;
    }

    function eqs(string memory a, bytes32 b) internal pure returns (bool result) {
        bytes memory ba = bytes(a);
        uint64 blen = 0;
        for (uint64 i = 0; i < 32; i++) {
            if (uint8(b >> (i * 8)) == 0) break;
            blen++;
        }
        if (ba.length != blen) return false;
        for (uint64 i = 0; i < blen; i++) {
            if (ba[i] != bytes1(uint8(b >> (i * 8)))) return false;
        }
        return true;
    }

    function cmp(string memory a, string memory b) internal pure returns (int64) {
        bytes memory ba = bytes(a);
        bytes memory bb = bytes(b);
        uint64 minLen = ba.length < bb.length ? ba.length : bb.length;
        for (uint64 i = 0; i < minLen; i++) {
            if (ba[i] < bb[i]) return -1;
            if (ba[i] > bb[i]) return 1;
        }
        if (ba.length < bb.length) return -1;
        if (ba.length > bb.length) return 1;
        return 0;
    }

    function packOne(string memory a) internal pure returns (bytes32 result) {
        bytes memory b = bytes(a);
        if (b.length == 0 || b.length > 31) return bytes32(0);
        result = bytes32(0);
        for (uint64 i = 0; i < b.length; i++) {
            result |= bytes32(uint256(uint64(uint8(b[i])))) << (i * 8);
        }
    }

    function unpackOne(bytes32 packed) internal pure returns (string memory result) {
        uint64 n = 0;
        for (uint64 i = 0; i < 32; i++) {
            if (uint8(packed >> (i * 8)) == 0) break;
            n++;
        }
        bytes memory b = new bytes(n);
        for (uint64 i = 0; i < n; i++) {
            b[i] = bytes1(uint8(packed >> (i * 8)));
        }
        result = string(b);
    }

    function packTwo(string memory a, string memory b) internal pure returns (bytes32 result) {
        bytes memory ba = bytes(a);
        bytes memory bb = bytes(b);
        uint64 totalLen = ba.length + bb.length;
        if (totalLen == 0 || totalLen > 30) return bytes32(0);
        result = bytes32(0);
        for (uint64 i = 0; i < ba.length; i++) {
            result |= bytes32(uint256(uint64(uint8(ba[i])))) << (i * 8);
        }
        for (uint64 i = 0; i < bb.length; i++) {
            result |= bytes32(uint256(uint64(uint8(bb[i])))) << ((ba.length + i) * 8);
        }
    }

    function unpackTwo(bytes32 packed)
        internal
        pure
        returns (string memory resultA, string memory resultB)
    {
        uint64 totalLen = 0;
        for (uint64 i = 0; i < 32; i++) {
            if (uint8(packed >> (i * 8)) == 0) break;
            totalLen++;
        }
        uint64 half = totalLen / 2;
        bytes memory ba = new bytes(half);
        bytes memory bb = new bytes(totalLen - half);
        for (uint64 i = 0; i < half; i++) {
            ba[i] = bytes1(uint8(packed >> (i * 8)));
        }
        for (uint64 i = 0; i < totalLen - half; i++) {
            bb[i] = bytes1(uint8(packed >> ((half + i) * 8)));
        }
        resultA = string(ba);
        resultB = string(bb);
    }

    function directReturn(string memory a) internal pure {
        // No-op on Solana: Yul return() is not available
    }
}