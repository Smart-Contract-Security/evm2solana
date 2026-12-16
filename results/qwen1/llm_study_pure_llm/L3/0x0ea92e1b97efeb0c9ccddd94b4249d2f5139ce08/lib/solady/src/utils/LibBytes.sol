// SPDX-License-Identifier: MIT
pragma solidity ^0.8.4;

/// @notice Library for byte-related operations.
/// @author Solady (https://github.com/vectorized/solady/blob/main/src/utils/LibBytes.sol)
library LibBytes {
    struct BytesStorage {
        bytes data;
    }

    uint256 internal constant NOT_FOUND = type(uint256).max;

    function set(BytesStorage storage $, bytes memory s) internal {
        $.data = s;
    }

    function setCalldata(BytesStorage storage $, bytes calldata s) internal {
        $.data = s;
    }

    function clear(BytesStorage storage $) internal {
        delete $.data;
    }

    function isEmpty(BytesStorage storage $) internal view returns (bool) {
        return $.data.length == 0;
    }

    function length(BytesStorage storage $) internal view returns (uint256) {
        return $.data.length;
    }

    function get(BytesStorage storage $) internal view returns (bytes memory) {
        return $.data;
    }

    function uint8At(BytesStorage storage $, uint256 i) internal view returns (uint8 result) {
        if (i < $.data.length) {
            result = uint8($.data[i]);
        }
    }

    function replace(bytes memory subject, bytes memory needle, bytes memory replacement)
        internal
        pure
        returns (bytes memory result)
    {
        if (needle.length == 0) return subject;
        if (subject.length == 0) return subject;
        bytes memory temp;
        uint256 idx = 0;
        while (true) {
            uint256 pos = _indexOf(subject, needle, idx);
            if (pos == NOT_FOUND) {
                if (idx == 0) return subject;
                bytes memory tail = _sliceMem(subject, idx, subject.length);
                return concat(temp, tail);
            }
            bytes memory before = _sliceMem(subject, idx, pos);
            temp = concat(temp, before);
            temp = concat(temp, replacement);
            idx = pos + needle.length;
            if (idx >= subject.length) break;
        }
        if (idx < subject.length) {
            bytes memory tail = _sliceMem(subject, idx, subject.length);
            temp = concat(temp, tail);
        }
        return temp;
    }

    function indexOf(bytes memory subject, bytes memory needle, uint256 from)
        internal
        pure
        returns (uint256)
    {
        return _indexOf(subject, needle, from);
    }

    function indexOfByte(bytes memory subject, bytes1 needle, uint256 from)
        internal
        pure
        returns (uint256)
    {
        if (from >= subject.length) return NOT_FOUND;
        for (uint256 i = from; i < subject.length; i++) {
            if (subject[i] == needle) return i;
        }
        return NOT_FOUND;
    }

    function indexOfByte(bytes memory subject, bytes1 needle)
        internal
        pure
        returns (uint256)
    {
        return indexOfByte(subject, needle, 0);
    }

    function indexOf(bytes memory subject, bytes memory needle) internal pure returns (uint256) {
        return _indexOf(subject, needle, 0);
    }

    function lastIndexOf(bytes memory subject, bytes memory needle, uint256 from)
        internal
        pure
        returns (uint256)
    {
        if (needle.length > subject.length) return NOT_FOUND;
        if (needle.length == 0) {
            if (from >= subject.length) return subject.length;
            return from;
        }
        uint256 maxStart = subject.length - needle.length;
        if (from > maxStart) from = maxStart;
        for (uint256 i = from + 1; i > 0; ) {
            i--;
            bool match_ = true;
            for (uint256 j = 0; j < needle.length; j++) {
                if (subject[i + j] != needle[j]) {
                    match_ = false;
                    break;
                }
            }
            if (match_) return i;
            if (i == 0) break;
        }
        return NOT_FOUND;
    }

    function lastIndexOf(bytes memory subject, bytes memory needle)
        internal
        pure
        returns (uint256)
    {
        return lastIndexOf(subject, needle, type(uint256).max);
    }

    function contains(bytes memory subject, bytes memory needle) internal pure returns (bool) {
        return _indexOf(subject, needle, 0) != NOT_FOUND;
    }

    function startsWith(bytes memory subject, bytes memory needle)
        internal
        pure
        returns (bool)
    {
        if (needle.length > subject.length) return false;
        for (uint256 i = 0; i < needle.length; i++) {
            if (subject[i] != needle[i]) return false;
        }
        return true;
    }

    function endsWith(bytes memory subject, bytes memory needle)
        internal
        pure
        returns (bool)
    {
        if (needle.length > subject.length) return false;
        uint256 offset = subject.length - needle.length;
        for (uint256 i = 0; i < needle.length; i++) {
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
        returns (bytes memory)
    {
        return _sliceMem(subject, start, end);
    }

    function slice(bytes memory subject, uint256 start)
        internal
        pure
        returns (bytes memory)
    {
        return _sliceMem(subject, start, type(uint256).max);
    }

    function sliceCalldata(bytes calldata subject, uint256 start, uint256 end)
        internal
        pure
        returns (bytes calldata result)
    {
        if (end > subject.length) end = subject.length;
        if (start > subject.length) start = subject.length;
        if (start >= end) {
            return subject[0:0];
        }
        return subject[start:end];
    }

    function sliceCalldata(bytes calldata subject, uint256 start)
        internal
        pure
        returns (bytes calldata result)
    {
        if (start > subject.length) start = subject.length;
        return subject[start:subject.length];
    }

    function truncate(bytes memory subject, uint256 n)
        internal
        pure
        returns (bytes memory)
    {
        if (n >= subject.length) return subject;
        return _sliceMem(subject, 0, n);
    }

    function truncatedCalldata(bytes calldata subject, uint256 n)
        internal
        pure
        returns (bytes calldata)
    {
        if (n >= subject.length) return subject;
        return subject[0:n];
    }

    function indicesOf(bytes memory subject, bytes memory needle)
        internal
        pure
        returns (uint256[] memory result)
    {
        uint256 count = 0;
        uint256[] memory temp = new uint256[](subject.length + 1);
        uint256 idx = 0;
        while (true) {
            uint256 pos = _indexOf(subject, needle, idx);
            if (pos == NOT_FOUND) break;
            temp[count++] = pos;
            if (needle.length == 0) {
                idx = pos + 1;
            } else {
                idx = pos + needle.length;
            }
        }
        result = new uint256[](count);
        for (uint256 i = 0; i < count; i++) {
            result[i] = temp[i];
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
            result[i] = _sliceMem(subject, prev, indices[i]);
            prev = indices[i] + delimiter.length;
        }
        result[indices.length] = _sliceMem(subject, prev, subject.length);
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

    function eq(bytes memory a, bytes memory b) internal pure returns (bool) {
        if (a.length != b.length) return false;
        for (uint256 i = 0; i < a.length; i++) {
            if (a[i] != b[i]) return false;
        }
        return true;
    }

    function eqs(bytes memory a, bytes32 b) internal pure returns (bool) {
        uint256 len = 0;
        for (uint256 i = 0; i < 32; i++) {
            if (b[i] == 0) {
                len = i;
                break;
            }
            if (i == 31) len = 32;
        }
        if (a.length != len) return false;
        for (uint256 i = 0; i < len; i++) {
            if (a[i] != b[i]) return false;
        }
        return true;
    }

    function cmp(bytes memory a, bytes memory b) internal pure returns (int256) {
        uint256 minLen = a.length < b.length ? a.length : b.length;
        for (uint256 i = 0; i < minLen; i++) {
            if (a[i] < b[i]) return -1;
            if (a[i] > b[i]) return 1;
        }
        if (a.length < b.length) return -1;
        if (a.length > b.length) return 1;
        return 0;
    }

    function load(bytes memory a, uint256 offset) internal pure returns (bytes32 result) {
        require(offset + 32 <= a.length, "out of bounds");
        for (uint256 i = 0; i < 32; i++) {
            result |= bytes32(uint256(uint8(a[offset + i])) << (248 - i * 8));
        }
    }

    function loadCalldata(bytes calldata a, uint256 offset)
        internal
        pure
        returns (bytes32 result)
    {
        require(offset + 32 <= a.length, "out of bounds");
        for (uint256 i = 0; i < 32; i++) {
            result |= bytes32(uint256(uint8(a[offset + i])) << (248 - i * 8));
        }
    }

    function staticStructInCalldata(bytes calldata a, uint256 offset)
        internal
        pure
        returns (bytes calldata result)
    {
        require(offset <= a.length, "out of bounds");
        return a[offset:a.length];
    }

    function dynamicStructInCalldata(bytes calldata a, uint256 offset)
        internal
        pure
        returns (bytes calldata result)
    {
        require(offset + 32 <= a.length, "out of bounds");
        uint256 s = 0;
        for (uint256 i = 0; i < 32; i++) {
            s = (s << 8) | uint8(a[offset + i]);
        }
        require(s <= a.length, "out of bounds");
        return a[s:a.length];
    }

    function bytesInCalldata(bytes calldata a, uint256 offset)
        internal
        pure
        returns (bytes calldata result)
    {
        require(offset + 32 <= a.length, "out of bounds");
        uint256 s = 0;
        for (uint256 i = 0; i < 32; i++) {
            s = (s << 8) | uint8(a[offset + i]);
        }
        require(s + 32 <= a.length, "out of bounds");
        uint256 len = 0;
        for (uint256 i = 0; i < 32; i++) {
            len = (len << 8) | uint8(a[s + i]);
        }
        require(s + 32 + len <= a.length, "out of bounds");
        return a[s + 32:s + 32 + len];
    }

    function checkInCalldata(bytes calldata x, bytes calldata a) internal pure {
        require(x.offset >= a.offset, "out of bounds");
        require(x.offset + x.length <= a.offset + a.length, "out of bounds");
    }

    function checkInCalldata(bytes[] calldata x, bytes calldata a) internal pure {
        for (uint256 i = 0; i < x.length; i++) {
            checkInCalldata(x[i], a);
        }
    }

    function emptyCalldata() internal pure returns (bytes calldata result) {
        bytes memory empty = new bytes(0);
        assembly {
            result.offset := add(empty, 0x20)
            result.length := 0
        }
    }

    function msbToAddress(bytes32 x) internal pure returns (address) {
        return address(bytes20(x));
    }

    function lsbToAddress(bytes32 x) internal pure returns (address) {
        return address(uint160(uint256(x)));
    }

    function _indexOf(bytes memory subject, bytes memory needle, uint256 from)
        private
        pure
        returns (uint256)
    {
        if (needle.length == 0) {
            if (from <= subject.length) return from;
            return subject.length;
        }
        if (from + needle.length > subject.length) return NOT_FOUND;
        for (uint256 i = from; i + needle.length <= subject.length; i++) {
            bool match_ = true;
            for (uint256 j = 0; j < needle.length; j++) {
                if (subject[i + j] != needle[j]) {
                    match_ = false;
                    break;
                }
            }
            if (match_) return i;
        }
        return NOT_FOUND;
    }

    function _sliceMem(bytes memory subject, uint256 start, uint256 end)
        private
        pure
        returns (bytes memory)
    {
        if (end > subject.length) end = subject.length;
        if (start > subject.length) start = subject.length;
        if (start >= end) return new bytes(0);
        bytes memory result = new bytes(end - start);
        for (uint256 i = 0; i < end - start; i++) {
            result[i] = subject[start + i];
        }
        return result;
    }
}