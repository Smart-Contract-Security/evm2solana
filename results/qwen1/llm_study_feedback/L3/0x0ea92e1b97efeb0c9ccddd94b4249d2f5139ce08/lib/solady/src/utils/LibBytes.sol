// SPDX-License-Identifier: MIT
pragma solidity ^0.8.4;

/// @notice Library for byte-related operations.
/// @author Solady (https://github.com/vectorized/solady/blob/main/src/utils/LibBytes.sol)
library LibBytes {
    struct BytesStorage {
        bytes32 _spacer;
    }

    uint256 internal constant NOT_FOUND = type(uint256).max;

    function set(BytesStorage storage $, bytes memory s) internal {
        uint256 n = s.length;
        if (n <= 31) {
            bytes32 packed = bytes32(n);
            for (uint256 i = 0; i < n; i++) {
                packed |= bytes32(uint256(uint8(s[i]))) >> ((i + 1) * 8);
            }
            $._spacer = packed;
        } else {
            $._spacer = bytes32(0xff | (n << 8));
            for (uint256 i = 0; i < n; i += 32) {
                bytes32 word;
                uint256 copyLen = n - i;
                if (copyLen > 32) copyLen = 32;
                for (uint256 j = 0; j < copyLen; j++) {
                    word |= bytes32(uint256(uint8(s[i + j]))) >> (j * 8);
                }
                $._spacer = word;
            }
        }
    }

    function setCalldata(BytesStorage storage $, bytes calldata s) internal {
        set($, s);
    }

    function clear(BytesStorage storage $) internal {
        delete $._spacer;
    }

    function isEmpty(BytesStorage storage $) internal view returns (bool) {
        return uint256($._spacer) & 0xff == uint256(0);
    }

    function length(BytesStorage storage $) internal view returns (uint256 result) {
        result = uint256($._spacer);
        uint256 n = result & 0xff;
        if (n == 0xff) {
            result = result >> 8;
        } else {
            result = n;
        }
    }

    function get(BytesStorage storage $) internal view returns (bytes memory result) {
        uint256 n = length($);
        result = new bytes(n);
        if (n <= 31) {
            bytes32 packed = $._spacer;
            for (uint256 i = 0; i < n; i++) {
                result[i] = bytes1(uint8(uint256(packed >> ((i + 1) * 8))));
            }
        } else {
            for (uint256 i = 0; i < n; i += 32) {
                bytes32 word = $._spacer;
                uint256 copyLen = n - i;
                if (copyLen > 32) copyLen = 32;
                for (uint256 j = 0; j < copyLen; j++) {
                    result[i + j] = bytes1(uint8(uint256(word >> (j * 8))));
                }
            }
        }
    }

    function uint8At(BytesStorage storage $, uint256 i) internal view returns (uint8 result) {
        bytes memory b = get($);
        if (i < b.length) {
            result = uint8(b[i]);
        }
    }

    function replace(bytes memory subject, bytes memory needle, bytes memory replacement)
        internal
        pure
        returns (bytes memory result)
    {
        if (needle.length == 0) return subject;
        bytes memory temp = new bytes(0);
        uint256 idx = 0;
        while (true) {
            uint256 found = indexOf(subject, needle, idx);
            if (found == NOT_FOUND) {
                bytes memory tail = slice(subject, idx);
                result = concat(temp, tail);
                break;
            }
            bytes memory before = slice(subject, idx, found);
            temp = concat(concat(temp, before), replacement);
            idx = found + needle.length;
        }
    }

    function indexOf(bytes memory subject, bytes memory needle, uint256 from)
        internal
        pure
        returns (uint256 result)
    {
        result = NOT_FOUND;
        uint256 subjectLen = subject.length;
        uint256 needleLen = needle.length;
        if (needleLen == 0) {
            return from <= subjectLen ? from : subjectLen;
        }
        if (from >= subjectLen || needleLen > subjectLen - from) {
            return result;
        }
        for (uint256 i = from; i <= subjectLen - needleLen; i++) {
            bool match_ = true;
            for (uint256 j = 0; j < needleLen; j++) {
                if (subject[i + j] != needle[j]) {
                    match_ = false;
                    break;
                }
            }
            if (match_) {
                return i;
            }
        }
    }

    function indexOfByte(bytes memory subject, bytes1 needle, uint256 from)
        internal
        pure
        returns (uint256 result)
    {
        result = NOT_FOUND;
        uint256 len = subject.length;
        if (from >= len) return result;
        for (uint256 i = from; i < len; i++) {
            if (subject[i] == needle) {
                return i;
            }
        }
    }

    function indexOfByte(bytes memory subject, bytes1 needle)
        internal
        pure
        returns (uint256 result)
    {
        return indexOfByte(subject, needle, 0);
    }

    function indexOf(bytes memory subject, bytes memory needle) internal pure returns (uint256) {
        return indexOf(subject, needle, 0);
    }

    function lastIndexOf(bytes memory subject, bytes memory needle, uint256 from)
        internal
        pure
        returns (uint256 result)
    {
        result = NOT_FOUND;
        uint256 subjectLen = subject.length;
        uint256 needleLen = needle.length;
        if (needleLen > subjectLen) return result;
        uint256 maxFrom = subjectLen - needleLen;
        if (from > maxFrom) from = maxFrom;
        for (uint256 i = from + 1; i > 0; i--) {
            uint256 idx = i - 1;
            bool match_ = true;
            for (uint256 j = 0; j < needleLen; j++) {
                if (subject[idx + j] != needle[j]) {
                    match_ = false;
                    break;
                }
            }
            if (match_) {
                return idx;
            }
        }
    }

    function lastIndexOf(bytes memory subject, bytes memory needle)
        internal
        pure
        returns (uint256)
    {
        return lastIndexOf(subject, needle, type(uint256).max);
    }

    function contains(bytes memory subject, bytes memory needle) internal pure returns (bool) {
        return indexOf(subject, needle) != NOT_FOUND;
    }

    function startsWith(bytes memory subject, bytes memory needle)
        internal
        pure
        returns (bool result)
    {
        uint256 n = needle.length;
        if (n > subject.length) return false;
        for (uint256 i = 0; i < n; i++) {
            if (subject[i] != needle[i]) return false;
        }
        return true;
    }

    function endsWith(bytes memory subject, bytes memory needle)
        internal
        pure
        returns (bool result)
    {
        uint256 n = needle.length;
        if (n > subject.length) return false;
        uint256 offset = subject.length - n;
        for (uint256 i = 0; i < n; i++) {
            if (subject[offset + i] != needle[i]) return false;
        }
        return true;
    }

    function repeat(bytes memory subject, uint256 times)
        internal
        pure
        returns (bytes memory result)
    {
        if (times == 0 || subject.length == 0) return new bytes(0);
        result = new bytes(subject.length * times);
        uint256 pos = 0;
        for (uint256 t = 0; t < times; t++) {
            for (uint256 i = 0; i < subject.length; i++) {
                result[pos++] = subject[i];
            }
        }
    }

    function slice(bytes memory subject, uint256 start, uint256 end)
        internal
        pure
        returns (bytes memory result)
    {
        uint256 l = subject.length;
        if (end > l) end = l;
        if (start > l) start = l;
        if (start >= end) return new bytes(0);
        uint256 n = end - start;
        result = new bytes(n);
        for (uint256 i = 0; i < n; i++) {
            result[i] = subject[start + i];
        }
    }

    function slice(bytes memory subject, uint256 start)
        internal
        pure
        returns (bytes memory result)
    {
        result = slice(subject, start, type(uint256).max);
    }

    function sliceCalldata(bytes calldata subject, uint256 start, uint256 end)
        internal
        pure
        returns (bytes memory result)
    {
        if (end > subject.length) end = subject.length;
        if (start > subject.length) start = subject.length;
        if (start >= end) {
            return new bytes(0);
        }
        uint256 n = end - start;
        result = new bytes(n);
        for (uint256 i = 0; i < n; i++) {
            result[i] = subject[start + i];
        }
    }

    function sliceCalldata(bytes calldata subject, uint256 start)
        internal
        pure
        returns (bytes memory result)
    {
        if (start > subject.length) start = subject.length;
        uint256 n = subject.length - start;
        result = new bytes(n);
        for (uint256 i = 0; i < n; i++) {
            result[i] = subject[start + i];
        }
    }

    function truncate(bytes memory subject, uint256 n)
        internal
        pure
        returns (bytes memory result)
    {
        if (n >= subject.length) return subject;
        result = new bytes(n);
        for (uint256 i = 0; i < n; i++) {
            result[i] = subject[i];
        }
    }

    function truncatedCalldata(bytes calldata subject, uint256 n)
        internal
        pure
        returns (bytes memory result)
    {
        if (n >= subject.length) return subject;
        result = new bytes(n);
        for (uint256 i = 0; i < n; i++) {
            result[i] = subject[i];
        }
    }

    function indicesOf(bytes memory subject, bytes memory needle)
        internal
        pure
        returns (uint256[] memory result)
    {
        uint256 count = 0;
        uint256 idx = 0;
        while (true) {
            idx = indexOf(subject, needle, idx);
            if (idx == NOT_FOUND) break;
            count++;
            idx += needle.length == 0 ? 1 : needle.length;
        }
        result = new uint256[](count);
        count = 0;
        idx = 0;
        while (true) {
            idx = indexOf(subject, needle, idx);
            if (idx == NOT_FOUND) break;
            result[count++] = idx;
            idx += needle.length == 0 ? 1 : needle.length;
        }
    }

    function split(bytes memory subject, bytes memory delimiter)
        internal
        pure
        returns (bytes[] memory result)
    {
        uint256[] memory indices = indicesOf(subject, delimiter);
        uint256 parts = indices.length + 1;
        result = new bytes[](parts);
        uint256 prev = 0;
        for (uint256 i = 0; i < indices.length; i++) {
            result[i] = slice(subject, prev, indices[i]);
            prev = indices[i] + delimiter.length;
        }
        result[indices.length] = slice(subject, prev);
    }

    function concat(bytes memory a, bytes memory b) internal pure returns (bytes memory result) {
        result = new bytes(a.length + b.length);
        uint256 pos = 0;
        for (uint256 i = 0; i < a.length; i++) {
            result[pos++] = a[i];
        }
        for (uint256 i = 0; i < b.length; i++) {
            result[pos++] = b[i];
        }
    }

    function eq(bytes memory a, bytes memory b) internal pure returns (bool result) {
        if (a.length != b.length) return false;
        for (uint256 i = 0; i < a.length; i++) {
            if (a[i] != b[i]) return false;
        }
        return true;
    }

    function eqs(bytes memory a, bytes32 b) internal pure returns (bool result) {
        uint256 len = 0;
        for (uint256 i = 0; i < 32; i++) {
            if (b[i] == 0) {
                len = i;
                break;
            }
            len = 32;
        }
        if (a.length != len) return false;
        for (uint256 i = 0; i < len; i++) {
            if (a[i] != b[i]) return false;
        }
        return true;
    }

    function cmp(bytes memory a, bytes memory b) internal pure returns (int256 result) {
        uint256 minLen = a.length < b.length ? a.length : b.length;
        for (uint256 i = 0; i < minLen; i++) {
            if (uint8(a[i]) < uint8(b[i])) return -1;
            if (uint8(a[i]) > uint8(b[i])) return 1;
        }
        if (a.length < b.length) return -1;
        if (a.length > b.length) return 1;
        return 0;
    }

    function directReturn(bytes memory a) internal pure {
        // Not supported on Solana/Solang
    }

    function directReturn(bytes[] memory a) internal pure {
        // Not supported on Solana/Solang
    }

    function load(bytes memory a, uint256 offset) internal pure returns (bytes32 result) {
        require(offset + 32 <= a.length, "out of bounds");
        for (uint256 i = 0; i < 32; i++) {
            result |= bytes32(uint256(uint8(a[offset + i]))) << ((31 - i) * 8);
        }
    }

    function loadCalldata(bytes calldata a, uint256 offset)
        internal
        pure
        returns (bytes32 result)
    {
        require(offset + 32 <= a.length, "out of bounds");
        for (uint256 i = 0; i < 32; i++) {
            result |= bytes32(uint256(uint8(a[offset + i]))) << ((31 - i) * 8);
        }
    }

    function staticStructInCalldata(bytes calldata a, uint256 offset)
        internal
        pure
        returns (bytes memory result)
    {
        require(offset <= a.length, "out of bounds");
        uint256 n = a.length - offset;
        result = new bytes(n);
        for (uint256 i = 0; i < n; i++) {
            result[i] = a[offset + i];
        }
    }

    function dynamicStructInCalldata(bytes calldata a, uint256 offset)
        internal
        pure
        returns (bytes memory result)
    {
        require(offset <= a.length, "out of bounds");
        uint256 n = a.length - offset;
        result = new bytes(n);
        for (uint256 i = 0; i < n; i++) {
            result[i] = a[offset + i];
        }
    }

    function bytesInCalldata(bytes calldata a, uint256 offset)
        internal
        pure
        returns (bytes memory result)
    {
        require(offset <= a.length, "out of bounds");
        uint256 n = a.length - offset;
        result = new bytes(n);
        for (uint256 i = 0; i < n; i++) {
            result[i] = a[offset + i];
        }
    }

    function checkInCalldata(bytes calldata x, bytes calldata a) internal pure {
        // No-op on Solana
    }

    function checkInCalldata(bytes[] calldata x, bytes calldata a) internal pure {
        // No-op on Solana
    }

    function emptyCalldata() internal pure returns (bytes memory result) {
        result = new bytes(0);
    }

    function msbToAddress(bytes32 x) internal pure returns (address) {
        bytes memory b = new bytes(32);
        for (uint256 i = 0; i < 32; i++) {
            b[i] = x[i];
        }
        address addr;
        for (uint256 i = 0; i < 32; i++) {
            addr = address(uint160(uint256(addr) | (uint256(uint8(b[i])) << ((31 - i) * 8))));
        }
        return addr;
    }

    function lsbToAddress(bytes32 x) internal pure returns (address) {
        return address(uint160(uint256(x)));
    }
}