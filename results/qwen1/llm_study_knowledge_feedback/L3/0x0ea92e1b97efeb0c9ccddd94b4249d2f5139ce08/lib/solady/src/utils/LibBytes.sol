// SPDX-License-Identifier: MIT

/// @notice Library for byte-related operations.
/// @author Solady (https://github.com/vectorized/solady/blob/main/src/utils/LibBytes.sol)
library LibBytes {
    struct BytesStorage {
        bytes32 _spacer;
    }

    uint64 internal constant NOT_FOUND = type(uint64).max;

    function set(BytesStorage storage $, bytes memory s) internal {
        bytes32 temp;
        for (uint64 i = 0; i < 32 && i < s.length; i++) {
            temp[i] = s[i];
        }
        $._spacer = temp;
    }

    function setCalldata(BytesStorage storage $, bytes calldata s) internal {
        bytes32 temp;
        for (uint64 i = 0; i < 32 && i < s.length; i++) {
            temp[i] = s[i];
        }
        $._spacer = temp;
    }

    function clear(BytesStorage storage $) internal {
        delete $._spacer;
    }

    function isEmpty(BytesStorage storage $) internal view returns (bool) {
        return uint256($._spacer) & 0xff == uint256(0);
    }

    function length(BytesStorage storage $) internal view returns (uint64 result) {
        uint256 packed = uint256($._spacer);
        uint256 n = packed & 0xff;
        if (n != 0xff) {
            result = uint64(n);
        } else {
            result = uint64(packed >> 8);
        }
    }

    function get(BytesStorage storage $) internal view returns (bytes memory result) {
        result = abi.encodePacked($._spacer);
    }

    function uint8At(BytesStorage storage $, uint64 i) internal view returns (uint8 result) {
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
        result = new bytes(0);
        uint64 i = 0;
        while (i <= subject.length - needle.length) {
            bool match_ = true;
            for (uint64 j = 0; j < needle.length; j++) {
                if (subject[i + j] != needle[j]) {
                    match_ = false;
                    break;
                }
            }
            if (match_) {
                result = concat(result, replacement);
                i += uint64(needle.length);
            } else {
                result = concat(result, abi.encodePacked(subject[i]));
                i++;
            }
        }
        while (i < subject.length) {
            result = concat(result, abi.encodePacked(subject[i]));
            i++;
        }
    }

    function indexOf(bytes memory subject, bytes memory needle, uint64 from)
        internal
        pure
        returns (uint64 result)
    {
        result = NOT_FOUND;
        if (needle.length == 0) {
            if (from <= subject.length) return from;
            return uint64(subject.length);
        }
        if (from + needle.length > subject.length) return NOT_FOUND;
        for (uint64 i = from; i <= subject.length - needle.length; i++) {
            bool match_ = true;
            for (uint64 j = 0; j < needle.length; j++) {
                if (subject[i + j] != needle[j]) {
                    match_ = false;
                    break;
                }
            }
            if (match_) return i;
        }
    }

    function indexOfByte(bytes memory subject, bytes1 needle, uint64 from)
        internal
        pure
        returns (uint64 result)
    {
        result = NOT_FOUND;
        for (uint64 i = from; i < subject.length; i++) {
            if (subject[i] == needle[0]) return i;
        }
    }

    function indexOfByte(bytes memory subject, bytes1 needle)
        internal
        pure
        returns (uint64 result)
    {
        return indexOfByte(subject, needle, 0);
    }

    function indexOf(bytes memory subject, bytes memory needle) internal pure returns (uint64) {
        return indexOf(subject, needle, 0);
    }

    function lastIndexOf(bytes memory subject, bytes memory needle, uint64 from)
        internal
        pure
        returns (uint64 result)
    {
        result = NOT_FOUND;
        if (needle.length > subject.length) return NOT_FOUND;
        uint64 start = from;
        if (start > subject.length - needle.length) {
            start = uint64(subject.length - needle.length);
        }
        for (uint64 i = start; ; ) {
            bool match_ = true;
            for (uint64 j = 0; j < needle.length; j++) {
                if (subject[i + j] != needle[j]) {
                    match_ = false;
                    break;
                }
            }
            if (match_) return i;
            if (i == 0) break;
            i--;
        }
    }

    function lastIndexOf(bytes memory subject, bytes memory needle)
        internal
        pure
        returns (uint64)
    {
        return lastIndexOf(subject, needle, type(uint64).max);
    }

    function contains(bytes memory subject, bytes memory needle) internal pure returns (bool) {
        return indexOf(subject, needle) != NOT_FOUND;
    }

    function startsWith(bytes memory subject, bytes memory needle)
        internal
        pure
        returns (bool result)
    {
        if (needle.length > subject.length) return false;
        for (uint64 i = 0; i < needle.length; i++) {
            if (subject[i] != needle[i]) return false;
        }
        return true;
    }

    function endsWith(bytes memory subject, bytes memory needle)
        internal
        pure
        returns (bool result)
    {
        if (needle.length > subject.length) return false;
        uint64 offset = uint64(subject.length - needle.length);
        for (uint64 i = 0; i < needle.length; i++) {
            if (subject[offset + i] != needle[i]) return false;
        }
        return true;
    }

    function repeat(bytes memory subject, uint64 times)
        internal
        pure
        returns (bytes memory result)
    {
        result = new bytes(0);
        for (uint64 i = 0; i < times; i++) {
            result = concat(result, subject);
        }
    }

    function slice(bytes memory subject, uint64 start, uint64 end)
        internal
        pure
        returns (bytes memory result)
    {
        if (end > subject.length) end = uint64(subject.length);
        if (start > end) start = end;
        uint64 len = end - start;
        result = new bytes(len);
        for (uint64 i = 0; i < len; i++) {
            result[i] = subject[start + i];
        }
    }

    function slice(bytes memory subject, uint64 start)
        internal
        pure
        returns (bytes memory result)
    {
        result = slice(subject, start, type(uint64).max);
    }

    function truncate(bytes memory subject, uint64 n)
        internal
        pure
        returns (bytes memory result)
    {
        if (n >= subject.length) return subject;
        result = slice(subject, 0, n);
    }

    function indicesOf(bytes memory subject, bytes memory needle)
        internal
        pure
        returns (uint64[] memory result)
    {
        uint64 count = 0;
        uint64 idx = 0;
        while (true) {
            idx = indexOf(subject, needle, idx);
            if (idx == NOT_FOUND) break;
            count++;
            idx += uint64(needle.length > 0 ? needle.length : 1);
        }
        result = new uint64[](count);
        count = 0;
        idx = 0;
        while (true) {
            idx = indexOf(subject, needle, idx);
            if (idx == NOT_FOUND) break;
            result[count] = idx;
            count++;
            idx += uint64(needle.length > 0 ? needle.length : 1);
        }
    }

    function split(bytes memory subject, bytes memory delimiter)
        internal
        pure
        returns (bytes[] memory result)
    {
        uint64[] memory indices = indicesOf(subject, delimiter);
        uint64 parts = uint64(indices.length) + 1;
        result = new bytes[](parts);
        uint64 prev = 0;
        for (uint64 i = 0; i < indices.length; i++) {
            result[i] = slice(subject, prev, indices[i]);
            prev = indices[i] + uint64(delimiter.length);
        }
        result[indices.length] = slice(subject, prev, uint64(subject.length));
    }

    function concat(bytes memory a, bytes memory b) internal pure returns (bytes memory result) {
        result = new bytes(a.length + b.length);
        for (uint64 i = 0; i < a.length; i++) {
            result[i] = a[i];
        }
        for (uint64 i = 0; i < b.length; i++) {
            result[a.length + i] = b[i];
        }
    }

    function eq(bytes memory a, bytes memory b) internal pure returns (bool result) {
        if (a.length != b.length) return false;
        for (uint64 i = 0; i < a.length; i++) {
            if (a[i] != b[i]) return false;
        }
        return true;
    }

    function eqs(bytes memory a, bytes32 b) internal pure returns (bool result) {
        uint64 len = 0;
        for (uint64 i = 0; i < 32; i++) {
            if (b[i] == 0) {
                len = i;
                break;
            }
            len = 32;
        }
        if (a.length != len) return false;
        for (uint64 i = 0; i < len; i++) {
            if (a[i] != b[i]) return false;
        }
        return true;
    }

    function cmp(bytes memory a, bytes memory b) internal pure returns (int64 result) {
        uint64 minLen = a.length < b.length ? a.length : b.length;
        for (uint64 i = 0; i < minLen; i++) {
            if (a[i] < b[i]) return -1;
            if (a[i] > b[i]) return 1;
        }
        if (a.length < b.length) return -1;
        if (a.length > b.length) return 1;
        return 0;
    }

    function load(bytes memory a, uint64 offset) internal pure returns (bytes32 result) {
        bytes memory padded = new bytes(32);
        for (uint64 i = 0; i < 32 && (offset + i) < a.length; i++) {
            padded[i] = a[offset + i];
        }
        bytes32 temp;
        for (uint64 i = 0; i < 32; i++) {
            temp[i] = padded[i];
        }
        result = temp;
    }

    function msbToAddress(bytes32 x) internal pure returns (address) {
        bytes20 b20;
        for (uint64 i = 0; i < 20; i++) {
            b20[i] = x[i];
        }
        address addr;
        assembly {
            addr := b20
        }
        return addr;
    }

    function lsbToAddress(bytes32 x) internal pure returns (address) {
        return address(uint160(uint256(x)));
    }
}