// SPDX-License-Identifier: MIT
pragma solidity ^0.8.4;

library LibString {
    struct StringStorage {
        bytes32 _spacer;
    }

    uint256 internal constant NOT_FOUND = type(uint256).max;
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
        if (sb.length == 0) {
            $._spacer = bytes32(0);
        } else if (sb.length < 32) {
            bytes32 r = bytes32(uint256(sb.length * 2));
            for (uint256 i = 0; i < sb.length; i++) {
                r |= bytes32(uint256(uint8(sb[i]))) << ((31 - i) * 8);
            }
            $._spacer = r;
        } else {
            $._spacer = keccak256(sb);
        }
    }

    function setCalldata(StringStorage storage $, string calldata s) internal {
        set($, string(s));
    }

    function clear(StringStorage storage $) internal {
        delete $._spacer;
    }

    function isEmpty(StringStorage storage $) internal view returns (bool) {
        return uint256($._spacer) & 0xff == uint256(0);
    }

    function length(StringStorage storage $) internal view returns (uint256) {
        uint256 v = uint256($._spacer);
        if (v & 1 == 0) {
            return v / 2;
        }
        return 0;
    }

    function get(StringStorage storage $) internal view returns (string memory) {
        uint256 v = uint256($._spacer);
        if (v & 1 == 0) {
            uint256 len = v / 2;
            if (len == 0) return "";
            bytes memory b = new bytes(len);
            for (uint256 i = 0; i < len; i++) {
                b[i] = bytes1(uint8((v >> ((31 - i) * 8)) & 0xff));
            }
            return string(b);
        }
        return "";
    }

    function uint8At(StringStorage storage $, uint256 i) internal view returns (uint8) {
        string memory s = get($);
        bytes memory b = bytes(s);
        require(i < b.length, "Index out of bounds");
        return uint8(b[i]);
    }

    function toString(uint256 value) internal pure returns (string memory result) {
        if (value == 0) return "0";
        uint256 temp = value;
        uint256 digits;
        while (temp != 0) {
            digits++;
            temp /= 10;
        }
        bytes memory buffer = new bytes(digits);
        temp = value;
        for (uint256 i = digits; i > 0; ) {
            i--;
            buffer[i] = bytes1(uint8(48 + (temp % 10)));
            temp /= 10;
        }
        result = string(buffer);
    }

    function toString(int256 value) internal pure returns (string memory result) {
        if (value >= 0) return toString(uint256(value));
        unchecked {
            result = toString(~uint256(value) + 1);
        }
        result = string(abi.encodePacked("-", result));
    }

    function toHexString(uint256 value, uint256 byteCount)
        internal
        pure
        returns (string memory result)
    {
        result = toHexStringNoPrefix(value, byteCount);
        result = string(abi.encodePacked("0x", result));
    }

    function toHexStringNoPrefix(uint256 value, uint256 byteCount)
        internal
        pure
        returns (string memory result)
    {
        bytes memory hexChars = "0123456789abcdef";
        bytes memory buffer = new bytes(byteCount * 2);
        uint256 temp = value;
        for (uint256 i = byteCount * 2; i > 0; ) {
            i--;
            buffer[i] = hexChars[temp & 0xf];
            temp >>= 4;
        }
        if (temp != 0) revert("HexLengthInsufficient");
        result = string(buffer);
    }

    function toHexString(uint256 value) internal pure returns (string memory result) {
        result = toHexStringNoPrefix(value);
        result = string(abi.encodePacked("0x", result));
    }

    function toMinimalHexString(uint256 value) internal pure returns (string memory result) {
        string memory hexStr = toHexStringNoPrefix(value);
        bytes memory b = bytes(hexStr);
        uint256 start = 0;
        while (start < b.length - 1 && b[start] == "0") {
            start++;
        }
        string memory trimmed;
        if (start == 0) {
            trimmed = hexStr;
        } else {
            bytes memory tb = new bytes(b.length - start);
            for (uint256 i = 0; i < tb.length; i++) {
                tb[i] = b[start + i];
            }
            trimmed = string(tb);
        }
        result = string(abi.encodePacked("0x", trimmed));
    }

    function toMinimalHexStringNoPrefix(uint256 value)
        internal
        pure
        returns (string memory result)
    {
        string memory hexStr = toHexStringNoPrefix(value);
        bytes memory b = bytes(hexStr);
        uint256 start = 0;
        while (start < b.length - 1 && b[start] == "0") {
            start++;
        }
        if (start == 0) {
            result = hexStr;
        } else {
            bytes memory tb = new bytes(b.length - start);
            for (uint256 i = 0; i < tb.length; i++) {
                tb[i] = b[start + i];
            }
            result = string(tb);
        }
    }

    function toHexStringNoPrefix(uint256 value) internal pure returns (string memory result) {
        if (value == 0) return "00";
        uint256 temp = value;
        uint256 byteCount;
        while (temp != 0) {
            byteCount++;
            temp >>= 8;
        }
        result = toHexStringNoPrefix(value, byteCount);
    }

    function toHexStringChecksummed(address value) internal pure returns (string memory result) {
        result = toHexString(value);
    }

    function toHexString(address value) internal pure returns (string memory result) {
        result = toHexStringNoPrefix(value);
        result = string(abi.encodePacked("0x", result));
    }

    function toHexStringNoPrefix(address value) internal pure returns (string memory result) {
        bytes memory hexChars = "0123456789abcdef";
        bytes memory buffer = new bytes(40);
        uint160 v = uint160(value);
        for (uint256 i = 40; i > 0; ) {
            i--;
            buffer[i] = hexChars[v & 0xf];
            v >>= 4;
        }
        result = string(buffer);
    }

    function toHexString(bytes memory raw) internal pure returns (string memory result) {
        result = toHexStringNoPrefix(raw);
        result = string(abi.encodePacked("0x", result));
    }

    function toHexStringNoPrefix(bytes memory raw) internal pure returns (string memory result) {
        bytes memory hexChars = "0123456789abcdef";
        uint256 n = raw.length;
        bytes memory buffer = new bytes(n * 2);
        for (uint256 i = 0; i < n; i++) {
            uint8 b = uint8(raw[i]);
            buffer[i * 2] = hexChars[b >> 4];
            buffer[i * 2 + 1] = hexChars[b & 0xf];
        }
        result = string(buffer);
    }

    function runeCount(string memory s) internal pure returns (uint256 result) {
        bytes memory b = bytes(s);
        uint256 len = b.length;
        result = 0;
        uint256 i = 0;
        while (i < len) {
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
        for (uint256 i = 0; i < b.length; i++) {
            if (uint8(b[i]) > 127) {
                result = false;
                break;
            }
        }
    }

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

    function to7BitASCIIAllowedLookup(string memory s) internal pure returns (uint128 result) {
        bytes memory b = bytes(s);
        for (uint256 i = 0; i < b.length; i++) {
            uint8 c = uint8(b[i]);
            if (c > 127) revert("StringNot7BitASCII");
            result |= uint128(1 << c);
        }
    }

    function replace(string memory subject, string memory needle, string memory replacement)
        internal
        pure
        returns (string memory)
    {
        bytes memory sub = bytes(subject);
        bytes memory need = bytes(needle);
        bytes memory rep = bytes(replacement);
        if (need.length == 0) return subject;
        uint256 count = 0;
        for (uint256 i = 0; i + need.length <= sub.length; i++) {
            bool match_ = true;
            for (uint256 j = 0; j < need.length; j++) {
                if (sub[i + j] != need[j]) { match_ = false; break; }
            }
            if (match_) { count++; i += need.length - 1; }
        }
        if (count == 0) return subject;
        bytes memory result = new bytes(sub.length + count * (rep.length - need.length));
        uint256 k = 0;
        for (uint256 i = 0; i < sub.length; ) {
            bool match_ = false;
            if (i + need.length <= sub.length) {
                match_ = true;
                for (uint256 j = 0; j < need.length; j++) {
                    if (sub[i + j] != need[j]) { match_ = false; break; }
                }
            }
            if (match_) {
                for (uint256 j = 0; j < rep.length; j++) result[k++] = rep[j];
                i += need.length;
            } else {
                result[k++] = sub[i++];
            }
        }
        return string(result);
    }

    function indexOf(string memory subject, string memory needle, uint256 from)
        internal
        pure
        returns (uint256)
    {
        bytes memory sub = bytes(subject);
        bytes memory need = bytes(needle);
        if (need.length == 0) return from <= sub.length ? from : NOT_FOUND;
        if (from + need.length > sub.length) return NOT_FOUND;
        for (uint256 i = from; i + need.length <= sub.length; i++) {
            bool match_ = true;
            for (uint256 j = 0; j < need.length; j++) {
                if (sub[i + j] != need[j]) { match_ = false; break; }
            }
            if (match_) return i;
        }
        return NOT_FOUND;
    }

    function indexOf(string memory subject, string memory needle) internal pure returns (uint256) {
        return indexOf(subject, needle, 0);
    }

    function lastIndexOf(string memory subject, string memory needle, uint256 from)
        internal
        pure
        returns (uint256)
    {
        bytes memory sub = bytes(subject);
        bytes memory need = bytes(needle);
        if (need.length == 0) return from <= sub.length ? from : sub.length;
        if (sub.length < need.length) return NOT_FOUND;
        uint256 maxStart = sub.length - need.length;
        uint256 start = from < maxStart ? from : maxStart;
        for (uint256 i = start + 1; i > 0; ) {
            i--;
            bool match_ = true;
            for (uint256 j = 0; j < need.length; j++) {
                if (sub[i + j] != need[j]) { match_ = false; break; }
            }
            if (match_) return i;
        }
        return NOT_FOUND;
    }

    function lastIndexOf(string memory subject, string memory needle)
        internal
        pure
        returns (uint256)
    {
        return lastIndexOf(subject, needle, type(uint256).max);
    }

    function contains(string memory subject, string memory needle) internal pure returns (bool) {
        return indexOf(subject, needle, 0) != NOT_FOUND;
    }

    function startsWith(string memory subject, string memory needle) internal pure returns (bool) {
        bytes memory sub = bytes(subject);
        bytes memory need = bytes(needle);
        if (need.length > sub.length) return false;
        for (uint256 i = 0; i < need.length; i++) {
            if (sub[i] != need[i]) return false;
        }
        return true;
    }

    function endsWith(string memory subject, string memory needle) internal pure returns (bool) {
        bytes memory sub = bytes(subject);
        bytes memory need = bytes(needle);
        if (need.length > sub.length) return false;
        uint256 offset = sub.length - need.length;
        for (uint256 i = 0; i < need.length; i++) {
            if (sub[offset + i] != need[i]) return false;
        }
        return true;
    }

    function repeat(string memory subject, uint256 times) internal pure returns (string memory) {
        bytes memory sub = bytes(subject);
        bytes memory result = new bytes(sub.length * times);
        uint256 k = 0;
        for (uint256 t = 0; t < times; t++) {
            for (uint256 i = 0; i < sub.length; i++) {
                result[k++] = sub[i];
            }
        }
        return string(result);
    }

    function slice(string memory subject, uint256 start, uint256 end)
        internal
        pure
        returns (string memory)
    {
        bytes memory sub = bytes(subject);
        if (start > sub.length) start = sub.length;
        if (end > sub.length) end = sub.length;
        if (start >= end) return "";
        bytes memory result = new bytes(end - start);
        for (uint256 i = start; i < end; i++) {
            result[i - start] = sub[i];
        }
        return string(result);
    }

    function slice(string memory subject, uint256 start) internal pure returns (string memory) {
        return slice(subject, start, type(uint256).max);
    }

    function indicesOf(string memory subject, string memory needle)
        internal
        pure
        returns (uint256[] memory)
    {
        bytes memory sub = bytes(subject);
        bytes memory need = bytes(needle);
        uint256 count = 0;
        if (need.length > 0) {
            for (uint256 i = 0; i + need.length <= sub.length; i++) {
                bool match_ = true;
                for (uint256 j = 0; j < need.length; j++) {
                    if (sub[i + j] != need[j]) { match_ = false; break; }
                }
                if (match_) { count++; i += need.length - 1; }
            }
        }
        uint256[] memory result = new uint256[](count);
        uint256 idx = 0;
        if (need.length > 0) {
            for (uint256 i = 0; i + need.length <= sub.length; i++) {
                bool match_ = true;
                for (uint256 j = 0; j < need.length; j++) {
                    if (sub[i + j] != need[j]) { match_ = false; break; }
                }
                if (match_) { result[idx++] = i; i += need.length - 1; }
            }
        }
        return result;
    }

    function split(string memory subject, string memory delimiter)
        internal
        pure
        returns (string[] memory result)
    {
        bytes memory sub = bytes(subject);
        bytes memory delim = bytes(delimiter);
        if (delim.length == 0) {
            result = new string[](1);
            result[0] = subject;
            return result;
        }
        uint256 count = 1;
        for (uint256 i = 0; i + delim.length <= sub.length; i++) {
            bool match_ = true;
            for (uint256 j = 0; j < delim.length; j++) {
                if (sub[i + j] != delim[j]) { match_ = false; break; }
            }
            if (match_) { count++; i += delim.length - 1; }
        }
        result = new string[](count);
        uint256 idx = 0;
        uint256 last = 0;
        for (uint256 i = 0; i + delim.length <= sub.length; i++) {
            bool match_ = true;
            for (uint256 j = 0; j < delim.length; j++) {
                if (sub[i + j] != delim[j]) { match_ = false; break; }
            }
            if (match_) {
                bytes memory part = new bytes(i - last);
                for (uint256 k = last; k < i; k++) part[k - last] = sub[k];
                result[idx++] = string(part);
                i += delim.length - 1;
                last = i + 1;
            }
        }
        bytes memory part = new bytes(sub.length - last);
        for (uint256 k = last; k < sub.length; k++) part[k - last] = sub[k];
        result[idx] = string(part);
    }

    function concat(string memory a, string memory b) internal pure returns (string memory) {
        return string(abi.encodePacked(a, b));
    }

    function toCase(string memory subject, bool toUpper)
        internal
        pure
        returns (string memory result)
    {
        bytes memory b = bytes(subject);
        bytes memory out = new bytes(b.length);
        for (uint256 i = 0; i < b.length; i++) {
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
        uint256 n = 0;
        while (n < 32 && s[n] != 0) {
            n++;
        }
        bytes memory b = new bytes(n);
        for (uint256 i = 0; i < n; i++) {
            b[i] = s[i];
        }
        result = string(b);
    }

    function normalizeSmallString(bytes32 s) internal pure returns (bytes32 result) {
        uint256 n = 0;
        while (n < 32 && s[n] != 0) {
            n++;
        }
        result = s;
        bytes memory rb = new bytes(32);
        for (uint256 i = 0; i < 32; i++) {
            rb[i] = result[i];
        }
        for (uint256 i = n; i < 32; i++) {
            rb[i] = 0x00;
        }
        result = bytes32(abi.decode(abi.encode(rb), (bytes32)));
    }

    function toSmallString(string memory s) internal pure returns (bytes32 result) {
        bytes memory b = bytes(s);
        if (b.length > 32) revert("TooBigForSmallString");
        for (uint256 i = 0; i < b.length; i++) {
            result |= bytes32(uint256(uint8(b[i])) << ((31 - i) * 8));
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
        uint256 oLen = 0;
        for (uint256 i = 0; i < b.length; i++) {
            uint8 c = uint8(b[i]);
            if (c == 34) {
                bytes memory esc = "&quot;";
                for (uint256 j = 0; j < 6; j++) out[oLen++] = esc[j];
            } else if (c == 38) {
                bytes memory esc = "&amp;";
                for (uint256 j = 0; j < 5; j++) out[oLen++] = esc[j];
            } else if (c == 39) {
                bytes memory esc = "&#39;";
                for (uint256 j = 0; j < 5; j++) out[oLen++] = esc[j];
            } else if (c == 60) {
                bytes memory esc = "&lt;";
                for (uint256 j = 0; j < 4; j++) out[oLen++] = esc[j];
            } else if (c == 62) {
                bytes memory esc = "&gt;";
                for (uint256 j = 0; j < 4; j++) out[oLen++] = esc[j];
            } else {
                out[oLen++] = b[i];
            }
        }
        bytes memory finalOut = new bytes(oLen);
        for (uint256 i = 0; i < oLen; i++) finalOut[i] = out[i];
        result = string(finalOut);
    }

    function escapeJSON(string memory s, bool addDoubleQuotes)
        internal
        pure
        returns (string memory result)
    {
        bytes memory b = bytes(s);
        bytes memory out = new bytes(b.length * 6 + 2);
        uint256 oLen = 0;
        if (addDoubleQuotes) out[oLen++] = bytes1(uint8(34));
        bytes memory hexChars = "0123456789abcdef";
        for (uint256 i = 0; i < b.length; i++) {
            uint8 c = uint8(b[i]);
            if (c == 34 || c == 92) {
                out[oLen++] = bytes1(uint8(92));
                out[oLen++] = b[i];
            } else if (c == 8) {
                out[oLen++] = bytes1(uint8(92));
                out[oLen++] = bytes1(uint8(98));
            } else if (c == 9) {
                out[oLen++] = bytes1(uint8(92));
                out[oLen++] = bytes1(uint8(116));
            } else if (c == 10) {
                out[oLen++] = bytes1(uint8(92));
                out[oLen++] = bytes1(uint8(110));
            } else if (c == 12) {
                out[oLen++] = bytes1(uint8(92));
                out[oLen++] = bytes1(uint8(102));
            } else if (c == 13) {
                out[oLen++] = bytes1(uint8(92));
                out[oLen++] = bytes1(uint8(114));
            } else if (c < 32) {
                out[oLen++] = bytes1(uint8(92));
                out[oLen++] = bytes1(uint8(117));
                out[oLen++] = bytes1(uint8(48));
                out[oLen++] = bytes1(uint8(48));
                out[oLen++] = hexChars[c >> 4];
                out[oLen++] = hexChars[c & 0xf];
            } else {
                out[oLen++] = b[i];
            }
        }
        if (addDoubleQuotes) out[oLen++] = bytes1(uint8(34));
        bytes memory finalOut = new bytes(oLen);
        for (uint256 i = 0; i < oLen; i++) finalOut[i] = out[i];
        result = string(finalOut);
    }

    function escapeJSON(string memory s) internal pure returns (string memory result) {
        result = escapeJSON(s, false);
    }

    function encodeURIComponent(string memory s) internal pure returns (string memory result) {
        bytes memory b = bytes(s);
        bytes memory out = new bytes(b.length * 3);
        uint256 oLen = 0;
        bytes memory hexChars = "0123456789ABCDEF";
        for (uint256 i = 0; i < b.length; i++) {
            uint8 c = uint8(b[i]);
            bool unreserved = (c >= 48 && c <= 57) || (c >= 65 && c <= 90) || (c >= 97 && c <= 122)
                || c == 45 || c == 95 || c == 46 || c == 33 || c == 126 || c == 42 || c == 39
                || c == 40 || c == 41;
            if (unreserved) {
                out[oLen++] = b[i];
            } else {
                out[oLen++] = bytes1(uint8(37));
                out[oLen++] = hexChars[c >> 4];
                out[oLen++] = hexChars[c & 0xf];
            }
        }
        bytes memory finalOut = new bytes(oLen);
        for (uint256 i = 0; i < oLen; i++) finalOut[i] = out[i];
        result = string(finalOut);
    }

    function eq(string memory a, string memory b) internal pure returns (bool result) {
        result = keccak256(bytes(a)) == keccak256(bytes(b));
    }

    function eqs(string memory a, bytes32 b) internal pure returns (bool result) {
        string memory bStr = fromSmallString(b);
        result = eq(a, bStr);
    }

    function cmp(string memory a, string memory b) internal pure returns (int256) {
        bytes memory ba = bytes(a);
        bytes memory bb = bytes(b);
        uint256 minLen = ba.length < bb.length ? ba.length : bb.length;
        for (uint256 i = 0; i < minLen; i++) {
            if (uint8(ba[i]) < uint8(bb[i])) return -1;
            if (uint8(ba[i]) > uint8(bb[i])) return 1;
        }
        if (ba.length < bb.length) return -1;
        if (ba.length > bb.length) return 1;
        return 0;
    }

    function packOne(string memory a) internal pure returns (bytes32 result) {
        bytes memory b = bytes(a);
        if (b.length == 0 || b.length > 31) return bytes32(0);
        result = bytes32(uint256(b.length) << 248);
        for (uint256 i = 0; i < b.length; i++) {
            result |= bytes32(uint256(uint8(b[i])) << ((30 - i) * 8));
        }
    }

    function unpackOne(bytes32 packed) internal pure returns (string memory result) {
        uint256 len = uint256(packed >> 248) & 0xff;
        if (len == 0 || len > 31) return "";
        bytes memory b = new bytes(len);
        for (uint256 i = 0; i < len; i++) {
            b[i] = bytes1(uint8(uint256(packed >> ((30 - i) * 8)) & 0xff));
        }
        result = string(b);
    }

    function packTwo(string memory a, string memory b) internal pure returns (bytes32 result) {
        bytes memory ba = bytes(a);
        bytes memory bb = bytes(b);
        uint256 totalLen = ba.length + bb.length;
        if (totalLen == 0 || totalLen > 30) return bytes32(0);
        result = bytes32(uint256(totalLen) << 248);
        uint256 offset = 1;
        for (uint256 i = 0; i < ba.length; i++) {
            result |= bytes32(uint256(uint8(ba[i])) << ((31 - offset) * 8));
            offset++;
        }
        for (uint256 i = 0; i < bb.length; i++) {
            result |= bytes32(uint256(uint8(bb[i])) << ((31 - offset) * 8));
            offset++;
        }
    }

    function unpackTwo(bytes32 packed)
        internal
        pure
        returns (string memory resultA, string memory resultB)
    {
        uint256 totalLen = uint256(packed >> 248) & 0xff;
        if (totalLen == 0 || totalLen > 30) {
            resultA = "";
            resultB = "";
            return (resultA, resultB);
        }
        uint256 lenA = totalLen / 2;
        uint256 lenB = totalLen - lenA;
        bytes memory ba = new bytes(lenA);
        bytes memory bb = new bytes(lenB);
        uint256 offset = 1;
        for (uint256 i = 0; i < lenA; i++) {
            ba[i] = bytes1(uint8(uint256(packed >> ((31 - offset) * 8)) & 0xff));
            offset++;
        }
        for (uint256 i = 0; i < lenB; i++) {
            bb[i] = bytes1(uint8(uint256(packed >> ((31 - offset) * 8)) & 0xff));
            offset++;
        }
        resultA = string(ba);
        resultB = string(bb);
    }

    function directReturn(string memory a) internal pure {
        // Solana does not support low-level EVM return assembly.
        // This is a no-op placeholder for Solana compatibility.
    }
}