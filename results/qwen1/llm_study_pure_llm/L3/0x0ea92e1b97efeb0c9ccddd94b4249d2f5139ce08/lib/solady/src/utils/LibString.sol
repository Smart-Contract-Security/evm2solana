// SPDX-License-Identifier: MIT
pragma solidity ^0.8.4;

import {LibBytes} from "./LibBytes.sol";

library LibString {
    struct StringStorage {
        bytes32 _spacer;
    }

    error HexLengthInsufficient();
    error TooBigForSmallString();
    error StringNot7BitASCII();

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
        LibBytes.set(bytesStorage($), bytes(s));
    }

    function setCalldata(StringStorage storage $, string calldata s) internal {
        LibBytes.setCalldata(bytesStorage($), bytes(s));
    }

    function clear(StringStorage storage $) internal {
        delete $._spacer;
    }

    function isEmpty(StringStorage storage $) internal view returns (bool) {
        return uint256($._spacer) & 0xff == uint256(0);
    }

    function length(StringStorage storage $) internal view returns (uint256) {
        return LibBytes.length(bytesStorage($));
    }

    function get(StringStorage storage $) internal view returns (string memory) {
        return string(LibBytes.get(bytesStorage($)));
    }

    function uint8At(StringStorage storage $, uint256 i) internal view returns (uint8) {
        return LibBytes.uint8At(bytesStorage($), i);
    }

    function bytesStorage(StringStorage storage $)
        internal
        pure
        returns (LibBytes.BytesStorage storage casted)
    {
        bytes32 slot;
        assembly {
            slot := $.slot
        }
        casted.slot = slot;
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
            string memory s = toString(~uint256(value) + 1);
            bytes memory sb = bytes(s);
            bytes memory buf = new bytes(sb.length + 1);
            buf[0] = "-";
            for (uint256 i = 0; i < sb.length; i++) {
                buf[i + 1] = sb[i];
            }
            result = string(buf);
        }
    }

    function toHexString(uint256 value, uint256 byteCount)
        internal
        pure
        returns (string memory result)
    {
        result = toHexStringNoPrefix(value, byteCount);
        bytes memory r = bytes(result);
        bytes memory buf = new bytes(r.length + 2);
        buf[0] = "0";
        buf[1] = "x";
        for (uint256 i = 0; i < r.length; i++) {
            buf[i + 2] = r[i];
        }
        result = string(buf);
    }

    function toHexStringNoPrefix(uint256 value, uint256 byteCount)
        internal
        pure
        returns (string memory result)
    {
        bytes memory hexChars = "0123456789abcdef";
        bytes memory buf = new bytes(byteCount * 2);
        uint256 temp = value;
        for (uint256 i = byteCount * 2; i > 0; ) {
            i--;
            buf[i] = hexChars[temp & 0xf];
            temp >>= 4;
        }
        if (temp != 0) revert HexLengthInsufficient();
        result = string(buf);
    }

    function toHexString(uint256 value) internal pure returns (string memory result) {
        result = toHexStringNoPrefix(value);
        bytes memory r = bytes(result);
        bytes memory buf = new bytes(r.length + 2);
        buf[0] = "0";
        buf[1] = "x";
        for (uint256 i = 0; i < r.length; i++) {
            buf[i + 2] = r[i];
        }
        result = string(buf);
    }

    function toMinimalHexString(uint256 value) internal pure returns (string memory result) {
        string memory noPrefix = toHexStringNoPrefix(value);
        bytes memory np = bytes(noPrefix);
        uint256 start = 0;
        while (start < np.length - 1 && np[start] == "0") {
            start++;
        }
        bytes memory buf = new bytes(np.length - start + 2);
        buf[0] = "0";
        buf[1] = "x";
        for (uint256 i = start; i < np.length; i++) {
            buf[i - start + 2] = np[i];
        }
        result = string(buf);
    }

    function toMinimalHexStringNoPrefix(uint256 value)
        internal
        pure
        returns (string memory result)
    {
        string memory noPrefix = toHexStringNoPrefix(value);
        bytes memory np = bytes(noPrefix);
        uint256 start = 0;
        while (start < np.length - 1 && np[start] == "0") {
            start++;
        }
        bytes memory buf = new bytes(np.length - start);
        for (uint256 i = start; i < np.length; i++) {
            buf[i - start] = np[i];
        }
        result = string(buf);
    }

    function toHexStringNoPrefix(uint256 value) internal pure returns (string memory result) {
        bytes memory hexChars = "0123456789abcdef";
        bytes memory buf = new bytes(64);
        uint256 temp = value;
        uint256 i = 64;
        do {
            i -= 2;
            buf[i + 1] = hexChars[temp & 0xf];
            buf[i] = hexChars[(temp >> 4) & 0xf];
            temp >>= 8;
        } while (temp != 0);
        bytes memory res = new bytes(64 - i);
        for (uint256 j = i; j < 64; j++) {
            res[j - i] = buf[j];
        }
        result = string(res);
    }

    function toHexStringChecksummed(address value) internal pure returns (string memory result) {
        result = toHexString(value);
    }

    function toHexString(address value) internal pure returns (string memory result) {
        result = toHexStringNoPrefix(value);
        bytes memory r = bytes(result);
        bytes memory buf = new bytes(r.length + 2);
        buf[0] = "0";
        buf[1] = "x";
        for (uint256 i = 0; i < r.length; i++) {
            buf[i + 2] = r[i];
        }
        result = string(buf);
    }

    function toHexStringNoPrefix(address value) internal pure returns (string memory result) {
        bytes memory hexChars = "0123456789abcdef";
        bytes memory buf = new bytes(40);
        uint160 v = uint160(value);
        for (uint256 i = 40; i > 0; ) {
            i--;
            buf[i] = hexChars[v & 0xf];
            v >>= 4;
        }
        result = string(buf);
    }

    function toHexString(bytes memory raw) internal pure returns (string memory result) {
        result = toHexStringNoPrefix(raw);
        bytes memory r = bytes(result);
        bytes memory buf = new bytes(r.length + 2);
        buf[0] = "0";
        buf[1] = "x";
        for (uint256 i = 0; i < r.length; i++) {
            buf[i + 2] = r[i];
        }
        result = string(buf);
    }

    function toHexStringNoPrefix(bytes memory raw) internal pure returns (string memory result) {
        bytes memory hexChars = "0123456789abcdef";
        uint256 n = raw.length;
        bytes memory buf = new bytes(n * 2);
        for (uint256 i = 0; i < n; i++) {
            uint8 b = uint8(raw[i]);
            buf[i * 2] = hexChars[b >> 4];
            buf[i * 2 + 1] = hexChars[b & 0xf];
        }
        result = string(buf);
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
            if ((allowed >> c) & 1 == 0) {
                result = false;
                break;
            }
        }
    }

    function to7BitASCIIAllowedLookup(string memory s) internal pure returns (uint128 result) {
        bytes memory b = bytes(s);
        for (uint256 i = 0; i < b.length; i++) {
            uint8 c = uint8(b[i]);
            if (c >= 128) revert StringNot7BitASCII();
            result |= uint128(1 << c);
        }
    }

    function replace(string memory subject, string memory needle, string memory replacement)
        internal
        pure
        returns (string memory)
    {
        return string(LibBytes.replace(bytes(subject), bytes(needle), bytes(replacement)));
    }

    function indexOf(string memory subject, string memory needle, uint256 from)
        internal
        pure
        returns (uint256)
    {
        return LibBytes.indexOf(bytes(subject), bytes(needle), from);
    }

    function indexOf(string memory subject, string memory needle) internal pure returns (uint256) {
        return LibBytes.indexOf(bytes(subject), bytes(needle), 0);
    }

    function lastIndexOf(string memory subject, string memory needle, uint256 from)
        internal
        pure
        returns (uint256)
    {
        return LibBytes.lastIndexOf(bytes(subject), bytes(needle), from);
    }

    function lastIndexOf(string memory subject, string memory needle)
        internal
        pure
        returns (uint256)
    {
        return LibBytes.lastIndexOf(bytes(subject), bytes(needle), type(uint256).max);
    }

    function contains(string memory subject, string memory needle) internal pure returns (bool) {
        return LibBytes.contains(bytes(subject), bytes(needle));
    }

    function startsWith(string memory subject, string memory needle) internal pure returns (bool) {
        return LibBytes.startsWith(bytes(subject), bytes(needle));
    }

    function endsWith(string memory subject, string memory needle) internal pure returns (bool) {
        return LibBytes.endsWith(bytes(subject), bytes(needle));
    }

    function repeat(string memory subject, uint256 times) internal pure returns (string memory) {
        return string(LibBytes.repeat(bytes(subject), times));
    }

    function slice(string memory subject, uint256 start, uint256 end)
        internal
        pure
        returns (string memory)
    {
        return string(LibBytes.slice(bytes(subject), start, end));
    }

    function slice(string memory subject, uint256 start) internal pure returns (string memory) {
        return string(LibBytes.slice(bytes(subject), start, type(uint256).max));
    }

    function indicesOf(string memory subject, string memory needle)
        internal
        pure
        returns (uint256[] memory)
    {
        return LibBytes.indicesOf(bytes(subject), bytes(needle));
    }

    function split(string memory subject, string memory delimiter)
        internal
        pure
        returns (string[] memory result)
    {
        bytes[] memory a = LibBytes.split(bytes(subject), bytes(delimiter));
        assembly {
            result := a
        }
    }

    function concat(string memory a, string memory b) internal pure returns (string memory) {
        return string(LibBytes.concat(bytes(a), bytes(b)));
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
        for (uint256 i = 0; i < 32; i++) {
            if (s[i] == 0) break;
            n++;
        }
        bytes memory buf = new bytes(n);
        for (uint256 i = 0; i < n; i++) {
            buf[i] = s[i];
        }
        result = string(buf);
    }

    function normalizeSmallString(bytes32 s) internal pure returns (bytes32 result) {
        result = s;
        bool found = false;
        for (uint256 i = 0; i < 32; i++) {
            if (found) {
                result[i] = 0;
            }
            if (result[i] == 0) {
                found = true;
            }
        }
    }

    function toSmallString(string memory s) internal pure returns (bytes32 result) {
        bytes memory b = bytes(s);
        if (b.length > 32) revert TooBigForSmallString();
        for (uint256 i = 0; i < b.length; i++) {
            result[i] = b[i];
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
        bytes memory buf = new bytes(b.length * 6);
        uint256 o = 0;
        for (uint256 i = 0; i < b.length; i++) {
            uint8 c = uint8(b[i]);
            if (c == 34) {
                bytes memory rep = bytes("&quot;");
                for (uint256 j = 0; j < rep.length; j++) buf[o++] = rep[j];
            } else if (c == 38) {
                bytes memory rep = bytes("&amp;");
                for (uint256 j = 0; j < rep.length; j++) buf[o++] = rep[j];
            } else if (c == 39) {
                bytes memory rep = bytes("&#39;");
                for (uint256 j = 0; j < rep.length; j++) buf[o++] = rep[j];
            } else if (c == 60) {
                bytes memory rep = bytes("&lt;");
                for (uint256 j = 0; j < rep.length; j++) buf[o++] = rep[j];
            } else if (c == 62) {
                bytes memory rep = bytes("&gt;");
                for (uint256 j = 0; j < rep.length; j++) buf[o++] = rep[j];
            } else {
                buf[o++] = b[i];
            }
        }
        bytes memory res = new bytes(o);
        for (uint256 i = 0; i < o; i++) res[i] = buf[i];
        result = string(res);
    }

    function escapeJSON(string memory s, bool addDoubleQuotes)
        internal
        pure
        returns (string memory result)
    {
        bytes memory b = bytes(s);
        bytes memory buf = new bytes(b.length * 6 + 2);
        uint256 o = 0;
        if (addDoubleQuotes) buf[o++] = bytes1(uint8(34));
        for (uint256 i = 0; i < b.length; i++) {
            uint8 c = uint8(b[i]);
            if (c == 34 || c == 92) {
                buf[o++] = bytes1(uint8(92));
                buf[o++] = b[i];
            } else if (c == 8) {
                buf[o++] = bytes1(uint8(92));
                buf[o++] = bytes1(uint8(98));
            } else if (c == 9) {
                buf[o++] = bytes1(uint8(92));
                buf[o++] = bytes1(uint8(116));
            } else if (c == 10) {
                buf[o++] = bytes1(uint8(92));
                buf[o++] = bytes1(uint8(110));
            } else if (c == 12) {
                buf[o++] = bytes1(uint8(92));
                buf[o++] = bytes1(uint8(102));
            } else if (c == 13) {
                buf[o++] = bytes1(uint8(92));
                buf[o++] = bytes1(uint8(114));
            } else if (c < 32) {
                bytes memory hexChars = "0123456789abcdef";
                buf[o++] = bytes1(uint8(92));
                buf[o++] = bytes1(uint8(117));
                buf[o++] = bytes1(uint8(48));
                buf[o++] = bytes1(uint8(48));
                buf[o++] = hexChars[c >> 4];
                buf[o++] = hexChars[c & 0xf];
            } else {
                buf[o++] = b[i];
            }
        }
        if (addDoubleQuotes) buf[o++] = bytes1(uint8(34));
        bytes memory res = new bytes(o);
        for (uint256 i = 0; i < o; i++) res[i] = buf[i];
        result = string(res);
    }

    function escapeJSON(string memory s) internal pure returns (string memory result) {
        result = escapeJSON(s, false);
    }

    function encodeURIComponent(string memory s) internal pure returns (string memory result) {
        bytes memory b = bytes(s);
        bytes memory hexChars = "0123456789ABCDEF";
        bytes memory buf = new bytes(b.length * 3);
        uint256 o = 0;
        for (uint256 i = 0; i < b.length; i++) {
            uint8 c = uint8(b[i]);
            bool unreserved = (c >= 48 && c <= 57) || (c >= 65 && c <= 90) || (c >= 97 && c <= 122)
                || c == 45 || c == 95 || c == 46 || c == 33 || c == 126 || c == 42 || c == 39
                || c == 40 || c == 41;
            if (unreserved) {
                buf[o++] = b[i];
            } else {
                buf[o++] = bytes1(uint8(37));
                buf[o++] = hexChars[c >> 4];
                buf[o++] = hexChars[c & 0xf];
            }
        }
        bytes memory res = new bytes(o);
        for (uint256 i = 0; i < o; i++) res[i] = buf[i];
        result = string(res);
    }

    function eq(string memory a, string memory b) internal pure returns (bool result) {
        bytes memory ba = bytes(a);
        bytes memory bb = bytes(b);
        if (ba.length != bb.length) return false;
        for (uint256 i = 0; i < ba.length; i++) {
            if (ba[i] != bb[i]) return false;
        }
        return true;
    }

    function eqs(string memory a, bytes32 b) internal pure returns (bool result) {
        bytes memory ba = bytes(a);
        uint256 n = 0;
        for (uint256 i = 0; i < 32; i++) {
            if (b[i] == 0) break;
            n++;
        }
        if (ba.length != n) return false;
        for (uint256 i = 0; i < n; i++) {
            if (ba[i] != b[i]) return false;
        }
        return true;
    }

    function cmp(string memory a, string memory b) internal pure returns (int256) {
        return LibBytes.cmp(bytes(a), bytes(b));
    }

    function packOne(string memory a) internal pure returns (bytes32 result) {
        bytes memory b = bytes(a);
        if (b.length == 0 || b.length > 31) return bytes32(0);
        for (uint256 i = 0; i < b.length; i++) {
            result |= bytes32(uint256(uint8(b[i]))) >> (i * 8);
        }
    }

    function unpackOne(bytes32 packed) internal pure returns (string memory result) {
        uint256 n = 0;
        for (uint256 i = 0; i < 32; i++) {
            if (packed[i] == 0) break;
            n++;
        }
        bytes memory buf = new bytes(n);
        for (uint256 i = 0; i < n; i++) {
            buf[i] = packed[i];
        }
        result = string(buf);
    }

    function packTwo(string memory a, string memory b) internal pure returns (bytes32 result) {
        bytes memory ba = bytes(a);
        bytes memory bb = bytes(b);
        uint256 totalLen = ba.length + bb.length;
        if (totalLen == 0 || totalLen > 30) return bytes32(0);
        result = bytes32(uint256(ba.length));
        for (uint256 i = 0; i < ba.length; i++) {
            result |= bytes32(uint256(uint8(ba[i]))) >> ((i + 1) * 8);
        }
        for (uint256 i = 0; i < bb.length; i++) {
            result |= bytes32(uint256(uint8(bb[i]))) >> ((i + 1 + ba.length) * 8);
        }
    }

    function unpackTwo(bytes32 packed)
        internal
        pure
        returns (string memory resultA, string memory resultB)
    {
        uint256 aLen = uint256(uint8(packed[0]));
        bytes memory bufA = new bytes(aLen);
        for (uint256 i = 0; i < aLen; i++) {
            bufA[i] = packed[i + 1];
        }
        resultA = string(bufA);
        uint256 bLen = 0;
        for (uint256 i = aLen + 1; i < 32; i++) {
            if (packed[i] == 0) break;
            bLen++;
        }
        bytes memory bufB = new bytes(bLen);
        for (uint256 i = 0; i < bLen; i++) {
            bufB[i] = packed[i + 1 + aLen];
        }
        resultB = string(bufB);
    }

    function directReturn(string memory a) internal pure {
        // Not supported on Solana/Solang; use normal return instead.
    }
}