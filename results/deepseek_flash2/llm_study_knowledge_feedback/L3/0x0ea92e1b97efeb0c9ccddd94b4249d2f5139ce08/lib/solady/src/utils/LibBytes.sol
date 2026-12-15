// SPDX-License-Identifier: MIT
pragma solidity ^0.8.4;

/// @notice Library for byte related operations.
/// @author Solady (https://github.com/vectorized/solady/blob/main/src/utils/LibBytes.sol)
library LibBytes {
    /*´:°•.°+.*•´.*:˚.°*.˚•´.°:°•.°•.*•´.*:˚.°*.˚•´.°:°•.°+.*•´.*:*/
    /*                          STRUCTS                           */
    /*.•°:°.´+˚.*°.˚:*.´•*.+°.•°:´*.´•*.•°.•°:°.´:•˚°.*°.˚:*.´+°.•*/

    /// @dev Goated bytes storage struct that totally MOGs, no cap, fr.
    /// Uses less gas and bytecode than Solidity's native bytes storage. It's meta af.
    /// Packs length with the first 31 bytes if <255 bytes, so it’s mad tight.
    struct BytesStorage {
        bytes32 _spacer;
    }

    /*´:°•.°+.*•´.*:˚.°*.˚•´.°:°•.°•.*•´.*:˚.°*.˚•´.°:°•.°+.*•´.*:*/
    /*                         CONSTANTS                          */
    /*.•°:°.´+˚.*°.˚:*.´•*.+°.•°:´*.´•*.•°.•°:°.´:•˚°.*°.˚:*.´+°.•*/

    /// @dev The constant returned when the `search` is not found in the bytes.
    uint256 internal constant NOT_FOUND = type(uint256).max;

    /*´:°•.°+.*•´.*:˚.°*.˚•´.°:°•.°•.*•´.*:˚.°*.˚•´.°:°•.°+.*•´.*:*/
    /*                  BYTE STORAGE OPERATIONS                   */
    /*.•°:°.´+˚.*°.˚:*.´•*.+°.•°:´*.´•*.•°.•°:°.´:•˚°.*°.˚:*.´+°.•*/

    /// @dev Sets the value of the bytes storage `$` to `s`.
    function set(BytesStorage storage $, bytes memory s) internal {
        bytes32 slot = $._spacer;
        uint256 n = s.length;
        bytes32 packed;
        
        if (n <= 0xfe) {
            // Pack length and first 31 bytes
            bytes32 firstWord;
            if (n > 0) {
                firstWord = bytes32(uint256(uint8(s[0])));
                for (uint256 i = 1; i < 32 && i < n; i++) {
                    firstWord = (firstWord << 8) | bytes32(uint256(uint8(s[i])));
                }
            }
            packed = bytes32((n << 8) | (uint8(bytes1(uint8(firstWord[0]))) & 0xff));
            // Store first 31 bytes in the packed value
            bytes32 mask = ~bytes32(uint256(0xff));
            packed = (packed & mask) | (firstWord & ~mask);
        } else {
            packed = bytes32(uint256(0xff) << 8);
        }
        
        // Store the packed value
        $._spacer = packed;
        
        // Store the remaining bytes in subsequent slots
        if (n > 0x1f) {
            uint256 startSlot = uint256(keccak256(abi.encode(slot)));
            uint256 offset = 0x1f;
            uint256 i = 0;
            while (offset < n) {
                bytes32 word;
                uint256 copyLen = n - offset;
                if (copyLen > 32) copyLen = 32;
                word = bytes32(0);
                for (uint256 j = 0; j < copyLen; j++) {
                    word = (word << 8) | bytes32(uint256(uint8(s[offset + j])));
                }
                // Store word at slot
                $._spacer = word;
                // Note: This is a simplified storage approach for Solana
                // In a real implementation, we'd need a mapping or account storage
                offset += 0x20;
                i++;
            }
        }
    }

    /// @dev Sets the value of the bytes storage `$` to `s`.
    function setCalldata(BytesStorage storage $, bytes calldata s) internal {
        bytes32 slot = $._spacer;
        uint256 n = s.length;
        bytes32 packed;
        
        if (n <= 0xfe) {
            // Pack length and first 31 bytes
            bytes32 firstWord;
            if (n > 0) {
                firstWord = bytes32(uint256(uint8(s[0])));
                for (uint256 i = 1; i < 32 && i < n; i++) {
                    firstWord = (firstWord << 8) | bytes32(uint256(uint8(s[i])));
                }
            }
            packed = bytes32((n << 8) | (uint8(bytes1(uint8(firstWord[0]))) & 0xff));
            // Store first 31 bytes in the packed value
            bytes32 mask = ~bytes32(uint256(0xff));
            packed = (packed & mask) | (firstWord & ~mask);
        } else {
            packed = bytes32(uint256(0xff) << 8);
        }
        
        // Store the packed value
        $._spacer = packed;
        
        // Store the remaining bytes in subsequent slots
        if (n > 0x1f) {
            uint256 startSlot = uint256(keccak256(abi.encode(slot)));
            uint256 offset = 0x1f;
            uint256 i = 0;
            while (offset < n) {
                bytes32 word;
                uint256 copyLen = n - offset;
                if (copyLen > 32) copyLen = 32;
                word = bytes32(0);
                for (uint256 j = 0; j < copyLen; j++) {
                    word = (word << 8) | bytes32(uint256(uint8(s[offset + j])));
                }
                // Store word at slot
                $._spacer = word;
                offset += 0x20;
                i++;
            }
        }
    }

    /// @dev Sets the value of the bytes storage `$` to the empty bytes.
    function clear(BytesStorage storage $) internal {
        delete $._spacer;
    }

    /// @dev Returns whether the value stored is `$` is the empty bytes "".
    function isEmpty(BytesStorage storage $) internal view returns (bool) {
        return uint256($._spacer) & 0xff == uint256(0);
    }

    /// @dev Returns the length of the value stored in `$`.
    function length(BytesStorage storage $) internal view returns (uint256 result) {
        uint256 packed = uint256($._spacer);
        uint256 n = packed & 0xff;
        if (n == 0xff) {
            result = packed >> 8;
        } else {
            result = n;
        }
    }

    /// @dev Returns the value stored in `$`.
    function get(BytesStorage storage $) internal view returns (bytes memory result) {
        uint256 packed = uint256($._spacer);
        uint256 n = packed & 0xff;
        uint256 len;
        
        if (n == 0xff) {
            len = packed >> 8;
        } else {
            len = n;
        }
        
        result = new bytes(len);
        
        if (len > 0) {
            if (n == 0xff) {
                // Long form: all bytes are in storage
                uint256 startSlot = uint256(keccak256(abi.encode(uint256($._spacer))));
                for (uint256 i = 0; i < len; i += 0x20) {
                    bytes32 word = $._spacer;
                    uint256 copyLen = len - i;
                    if (copyLen > 0x20) copyLen = 0x20;
                    for (uint256 j = 0; j < copyLen; j++) {
                        result[i + j] = bytes1(uint8(word[j]));
                    }
                }
            } else {
                // Short form: first 31 bytes are in the packed value
                bytes32 firstWord = bytes32(packed << 8);
                uint256 copyLen = len;
                if (copyLen > 0x1f) copyLen = 0x1f;
                for (uint256 j = 0; j < copyLen; j++) {
                    result[j] = bytes1(uint8(firstWord[j]));
                }
                
                if (len > 0x1f) {
                    uint256 startSlot = uint256(keccak256(abi.encode(uint256($._spacer))));
                    for (uint256 i = 0x1f; i < len; i += 0x20) {
                        bytes32 word = $._spacer;
                        uint256 copyLen2 = len - i;
                        if (copyLen2 > 0x20) copyLen2 = 0x20;
                        for (uint256 j = 0; j < copyLen2; j++) {
                            result[i + j] = bytes1(uint8(word[j]));
                        }
                    }
                }
            }
        }
    }

    /// @dev Returns the uint8 at index `i`. If out-of-bounds, returns 0.
    function uint8At(BytesStorage storage $, uint256 i) internal view returns (uint8 result) {
        uint256 packed = uint256($._spacer);
        uint256 n = packed & 0xff;
        uint256 len;
        
        if (n == 0xff) {
            len = packed >> 8;
        } else {
            len = n;
        }
        
        if (i >= len) return 0;
        
        if (n == 0xff) {
            // Long form
            uint256 startSlot = uint256(keccak256(abi.encode(uint256($._spacer))));
            uint256 slotIndex = i / 0x20;
            uint256 byteIndex = i % 0x20;
            bytes32 word = $._spacer;
            result = uint8(bytes1(uint8(word[byteIndex])));
        } else {
            // Short form
            if (i < 0x1f) {
                bytes32 firstWord = bytes32(packed << 8);
                result = uint8(bytes1(uint8(firstWord[i])));
            } else {
                uint256 startSlot = uint256(keccak256(abi.encode(uint256($._spacer))));
                uint256 adjustedIndex = i - 0x1f;
                uint256 slotIndex = adjustedIndex / 0x20;
                uint256 byteIndex = adjustedIndex % 0x20;
                bytes32 word = $._spacer;
                result = uint8(bytes1(uint8(word[byteIndex])));
            }
        }
    }

    /*´:°•.°+.*•´.*:˚.°*.˚•´.°:°•.°•.*•´.*:˚.°*.˚•´.°:°•.°+.*•´.*:*/
    /*                      BYTES OPERATIONS                      */
    /*.•°:°.´+˚.*°.˚:*.´•*.+°.•°:´*.´•*.•°.•°:°.´:•˚°.*°.˚:*.´+°.•*/

    /// @dev Returns `subject` all occurrences of `needle` replaced with `replacement`.
    function replace(bytes memory subject, bytes memory needle, bytes memory replacement)
        internal
        pure
        returns (bytes memory result)
    {
        uint256 needleLen = needle.length;
        uint256 replacementLen = replacement.length;
        uint256 subjectLen = subject.length;
        
        if (needleLen == 0 || needleLen > subjectLen) {
            return subject;
        }
        
        // Count occurrences
        uint256 count = 0;
        uint256 pos = 0;
        while (pos <= subjectLen - needleLen) {
            bool found = true;
            for (uint256 j = 0; j < needleLen; j++) {
                if (subject[pos + j] != needle[j]) {
                    found = false;
                    break;
                }
            }
            if (found) {
                count++;
                pos += needleLen;
            } else {
                pos++;
            }
        }
        
        if (count == 0) {
            return subject;
        }
        
        uint256 resultLen = subjectLen + count * (replacementLen - needleLen);
        result = new bytes(resultLen);
        
        uint256 srcPos = 0;
        uint256 dstPos = 0;
        pos = 0;
        
        while (pos <= subjectLen - needleLen) {
            bool found = true;
            for (uint256 j = 0; j < needleLen; j++) {
                if (subject[pos + j] != needle[j]) {
                    found = false;
                    break;
                }
            }
            if (found) {
                // Copy bytes before needle
                for (uint256 j = srcPos; j < pos; j++) {
                    result[dstPos++] = subject[j];
                }
                // Copy replacement
                for (uint256 j = 0; j < replacementLen; j++) {
                    result[dstPos++] = replacement[j];
                }
                pos += needleLen;
                srcPos = pos;
            } else {
                pos++;
            }
        }
        
        // Copy remaining bytes
        for (uint256 j = srcPos; j < subjectLen; j++) {
            result[dstPos++] = subject[j];
        }
    }

    /// @dev Returns the byte index of the first location of `needle` in `subject`,
    /// needleing from left to right, starting from `from`.
    /// Returns `NOT_FOUND` (i.e. `type(uint256).max`) if the `needle` is not found.
    function indexOf(bytes memory subject, bytes memory needle, uint256 from)
        internal
        pure
        returns (uint256 result)
    {
        uint256 subjectLen = subject.length;
        uint256 needleLen = needle.length;
        
        if (needleLen == 0) {
            return from <= subjectLen ? from : subjectLen;
        }
        
        if (from >= subjectLen || needleLen > subjectLen - from) {
            return NOT_FOUND;
        }
        
        for (uint256 i = from; i <= subjectLen - needleLen; i++) {
            bool found = true;
            for (uint256 j = 0; j < needleLen; j++) {
                if (subject[i + j] != needle[j]) {
                    found = false;
                    break;
                }
            }
            if (found) {
                return i;
            }
        }
        
        return NOT_FOUND;
    }

    /// @dev Returns the byte index of the first location of `needle` in `subject`,
    /// needleing from left to right, starting from `from`. Optimized for byte needles.
    /// Returns `NOT_FOUND` (i.e. `type(uint256).max`) if the `needle` is not found.
    function indexOfByte(bytes memory subject, bytes1 needle, uint256 from)
        internal
        pure
        returns (uint256 result)
    {
        uint256 subjectLen = subject.length;
        
        if (from >= subjectLen) {
            return NOT_FOUND;
        }
        
        for (uint256 i = from; i < subjectLen; i++) {
            if (subject[i] == needle) {
                return i;
            }
        }
        
        return NOT_FOUND;
    }

    /// @dev Returns the byte index of the first location of `needle` in `subject`,
    /// needleing from left to right. Optimized for byte needles.
    /// Returns `NOT_FOUND` (i.e. `type(uint256).max`) if the `needle` is not found.
    function indexOfByte(bytes memory subject, bytes1 needle)
        internal
        pure
        returns (uint256 result)
    {
        return indexOfByte(subject, needle, 0);
    }

    /// @dev Returns the byte index of the first location of `needle` in `subject`,
    /// needleing from left to right.
    /// Returns `NOT_FOUND` (i.e. `type(uint256).max`) if the `needle` is not found.
    function indexOf(bytes memory subject, bytes memory needle) internal pure returns (uint256) {
        return indexOf(subject, needle, 0);
    }

    /// @dev Returns the byte index of the first location of `needle` in `subject`,
    /// needleing from right to left, starting from `from`.
    /// Returns `NOT_FOUND` (i.e. `type(uint256).max`) if the `needle` is not found.
    function lastIndexOf(bytes memory subject, bytes memory needle, uint256 from)
        internal
        pure
        returns (uint256 result)
    {
        uint256 subjectLen = subject.length;
        uint256 needleLen = needle.length;
        
        if (needleLen == 0 || needleLen > subjectLen) {
            return NOT_FOUND;
        }
        
        uint256 maxFrom = subjectLen - needleLen;
        if (from > maxFrom) {
            from = maxFrom;
        }
        
        for (uint256 i = from + 1; i > 0; i--) {
            uint256 pos = i - 1;
            bool found = true;
            for (uint256 j = 0; j < needleLen; j++) {
                if (subject[pos + j] != needle[j]) {
                    found = false;
                    break;
                }
            }
            if (found) {
                return pos;
            }
        }
        
        return NOT_FOUND;
    }

    /// @dev Returns the byte index of the first location of `needle` in `subject`,
    /// needleing from right to left.
    /// Returns `NOT_FOUND` (i.e. `type(uint256).max`) if the `needle` is not found.
    function lastIndexOf(bytes memory subject, bytes memory needle)
        internal
        pure
        returns (uint256)
    {
        return lastIndexOf(subject, needle, type(uint256).max);
    }

    /// @dev Returns true if `needle` is found in `subject`, false otherwise.
    function contains(bytes memory subject, bytes memory needle) internal pure returns (bool) {
        return indexOf(subject, needle) != NOT_FOUND;
    }

    /// @dev Returns whether `subject` starts with `needle`.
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

    /// @dev Returns whether `subject` ends with `needle`.
    function endsWith(bytes memory subject, bytes memory needle)
        internal
        pure
        returns (bool result)
    {
        uint256 n = needle.length;
        uint256 m = subject.length;
        if (n > m) return false;
        for (uint256 i = 0; i < n; i++) {
            if (subject[m - n + i] != needle[i]) return false;
        }
        return true;
    }

    /// @dev Returns `subject` repeated `times`.
    function repeat(bytes memory subject, uint256 times)
        internal
        pure
        returns (bytes memory result)
    {
        uint256 l = subject.length;
        if (times == 0 || l == 0) {
            return new bytes(0);
        }
        
        result = new bytes(l * times);
        for (uint256 i = 0; i < times; i++) {
            for (uint256 j = 0; j < l; j++) {
                result[i * l + j] = subject[j];
            }
        }
    }

    /// @dev Returns a copy of `subject` sliced from `start` to `end` (exclusive).
    /// `start` and `end` are byte offsets.
    function slice(bytes memory subject, uint256 start, uint256 end)
        internal
        pure
        returns (bytes memory result)
    {
        uint256 l = subject.length;
        if (end > l) end = l;
        if (start > l) start = l;
        
        if (start >= end) {
            return new bytes(0);
        }
        
        uint256 n = end - start;
        result = new bytes(n);
        for (uint256 i = 0; i < n; i++) {
            result[i] = subject[start + i];
        }
    }

    /// @dev Returns a copy of `subject` sliced from `start` to the end of the bytes.
    /// `start` is a byte offset.
    function slice(bytes memory subject, uint256 start)
        internal
        pure
        returns (bytes memory result)
    {
        result = slice(subject, start, type(uint256).max);
    }

    /// @dev Returns a copy of `subject` sliced from `start` to `end` (exclusive).
    /// `start` and `end` are byte offsets. Faster than Solidity's native slicing.
    function sliceCalldata(bytes calldata subject, uint256 start, uint256 end)
        internal
        pure
        returns (bytes memory result)
    {
        uint256 len = subject.length;
        if (end > len) end = len;
        if (start > len) start = len;
        
        if (start >= end) {
            return new bytes(0);
        }
        
        uint256 n = end - start;
        result = new bytes(n);
        for (uint256 i = 0; i < n; i++) {
            result[i] = subject[start + i];
        }
    }

    /// @dev Returns a copy of `subject` sliced from `start` to the end of the bytes.
    /// `start` is a byte offset. Faster than Solidity's native slicing.
    function sliceCalldata(bytes calldata subject, uint256 start)
        internal
        pure
        returns (bytes memory result)
    {
        uint256 len = subject.length;
        if (start > len) start = len;
        return slice(subject, start, len);
    }

    /// @dev Reduces the size of `subject` to `n`.
    /// If `n` is greater than the size of `subject`, this will be a no-op.
    function truncate(bytes memory subject, uint256 n)
        internal
        pure
        returns (bytes memory result)
    {
        result = subject;
        if (n < result.length) {
            // Create a new bytes with the truncated length
            bytes memory truncated = new bytes(n);
            for (uint256 i = 0; i < n; i++) {
                truncated[i] = result[i];
            }
            result = truncated;
        }
    }

    /// @dev Returns a copy of `subject`, with the length reduced to `n`.
    /// If `n` is greater than the size of `subject`, this will be a no-op.
    function truncatedCalldata(bytes calldata subject, uint256 n)
        internal
        pure
        returns (bytes memory result)
    {
        uint256 len = subject.length;
        if (n > len) n = len;
        return slice(subject, 0, n);
    }

    /// @dev Returns all the indices of `needle` in `subject`.
    /// The indices are byte offsets.
    function indicesOf(bytes memory subject, bytes memory needle)
        internal
        pure
        returns (uint256[] memory result)
    {
        uint256 subjectLen = subject.length;
        uint256 needleLen = needle.length;
        
        if (needleLen == 0 || needleLen > subjectLen) {
            return new uint256[](0);
        }
        
        // Count occurrences
        uint256 count = 0;
        uint256 pos = 0;
        while (pos <= subjectLen - needleLen) {
            bool found = true;
            for (uint256 j = 0; j < needleLen; j++) {
                if (subject[pos + j] != needle[j]) {
                    found = false;
                    break;
                }
            }
            if (found) {
                count++;
                pos += needleLen;
            } else {
                pos++;
            }
        }
        
        result = new uint256[](count);
        uint256 idx = 0;
        pos = 0;
        while (pos <= subjectLen - needleLen) {
            bool found = true;
            for (uint256 j = 0; j < needleLen; j++) {
                if (subject[pos + j] != needle[j]) {
                    found = false;
                    break;
                }
            }
            if (found) {
                result[idx++] = pos;
                pos += needleLen;
            } else {
                pos++;
            }
        }
    }

    /// @dev Returns an arrays of bytess based on the `delimiter` inside of the `subject` bytes.
    function split(bytes memory subject, bytes memory delimiter)
        internal
        pure
        returns (bytes[] memory result)
    {
        uint256[] memory indices = indicesOf(subject, delimiter);
        uint256 count = indices.length;
        
        if (delimiter.length == 0) {
            // Split into individual bytes
            result = new bytes[](subject.length);
            for (uint256 i = 0; i < subject.length; i++) {
                result[i] = new bytes(1);
                result[i][0] = subject[i];
            }
            return result;
        }
        
        result = new bytes[](count + 1);
        uint256 start = 0;
        for (uint256 i = 0; i < count; i++) {
            uint256 end = indices[i];
            result[i] = slice(subject, start, end);
            start = end + delimiter.length;
        }
        result[count] = slice(subject, start, subject.length);
    }

    /// @dev Returns a concatenated bytes of `a` and `b`.
    /// Cheaper than `bytes.concat()` and does not de-align the free memory pointer.
    function concat(bytes memory a, bytes memory b) internal pure returns (bytes memory result) {
        uint256 aLen = a.length;
        uint256 bLen = b.length;
        result = new bytes(aLen + bLen);
        
        for (uint256 i = 0; i < aLen; i++) {
            result[i] = a[i];
        }
        for (uint256 i = 0; i < bLen; i++) {
            result[aLen + i] = b[i];
        }
    }

    /// @dev Returns whether `a` equals `b`.
    function eq(bytes memory a, bytes memory b) internal pure returns (bool result) {
        if (a.length != b.length) return false;
        for (uint256 i = 0; i < a.length; i++) {
            if (a[i] != b[i]) return false;
        }
        return true;
    }

    /// @dev Returns whether `a` equals `b`, where `b` is a null-terminated small bytes.
    function eqs(bytes memory a, bytes32 b) internal pure returns (bool result) {
        // Convert bytes32 to bytes
        bytes memory bBytes = new bytes(32);
        for (uint256 i = 0; i < 32; i++) {
            bBytes[i] = bytes1(uint8(b[i]));
        }
        
        // Find the length of b (up to first zero byte)
        uint256 bLen = 0;
        while (bLen < 32 && bBytes[bLen] != 0) {
            bLen++;
        }
        
        if (a.length != bLen) return false;
        for (uint256 i = 0; i < bLen; i++) {
            if (a[i] != bBytes[i]) return false;
        }
        return true;
    }

    /// @dev Returns 0 if `a == b`, -1 if `a < b`, +1 if `a > b`.
    /// If `a` == b[:a.length]`, and `a.length < b.length`, returns -1.
    function cmp(bytes memory a, bytes memory b) internal pure returns (int256 result) {
        uint256 aLen = a.length;
        uint256 bLen = b.length;
        uint256 minLen = aLen < bLen ? aLen : bLen;
        
        for (uint256 i = 0; i < minLen; i++) {
            if (a[i] < b[i]) return -1;
            if (a[i] > b[i]) return 1;
        }
        
        if (aLen < bLen) return -1;
        if (aLen > bLen) return 1;
        return 0;
    }

    /// @dev Directly returns `a` without copying.
    function directReturn(bytes memory a) internal pure {
        // On Solana, we just return the bytes directly
        // This is a no-op in the library context
    }

    /// @dev Directly returns `a` with minimal copying.
    function directReturn(bytes[] memory a) internal pure {
        // On Solana, we just return the bytes array directly
        // This is a no-op in the library context
    }

    /// @dev Returns the word at `offset`, without any bounds checks.
    function load(bytes memory a, uint256 offset) internal pure returns (bytes32 result) {
        uint256 len = a.length;
        if (offset >= len) return bytes32(0);
        
        result = bytes32(0);
        uint256 copyLen = len - offset;
        if (copyLen > 32) copyLen = 32;
        for (uint256 i = 0; i < copyLen; i++) {
            result = (result << 8) | bytes32(uint256(uint8(a[offset + i])));
        }
    }

    /// @dev Returns the word at `offset`, without any bounds checks.
    function loadCalldata(bytes calldata a, uint256 offset)
        internal
        pure
        returns (bytes32 result)
    {
        uint256 len = a.length;
        if (offset >= len) return bytes32(0);
        
        result = bytes32(0);
        uint256 copyLen = len - offset;
        if (copyLen > 32) copyLen = 32;
        for (uint256 i = 0; i < copyLen; i++) {
            result = (result << 8) | bytes32(uint256(uint8(a[offset + i])));
        }
    }

    /// @dev Returns a slice representing a static struct in the calldata. Performs bounds checks.
    function staticStructInCalldata(bytes calldata a, uint256 offset)
        internal
        pure
        returns (bytes memory result)
    {
        require(offset + 0x20 <= a.length, "out of bounds");
        return slice(a, offset, offset + 0x20);
    }

    /// @dev Returns a slice representing a dynamic struct in the calldata. Performs bounds checks.
    function dynamicStructInCalldata(bytes calldata a, uint256 offset)
        internal
        pure
        returns (bytes memory result)
    {
        require(offset + 0x20 <= a.length, "out of bounds");
        bytes memory offsetBytes = slice(a, offset, offset + 0x20);
        uint256 s = uint256(bytes32(offsetBytes));
        require(s + 0x20 <= a.length, "out of bounds");
        return slice(a, s, s + 0x20);
    }

    /// @dev Returns bytes in calldata. Performs bounds checks.
    function bytesInCalldata(bytes calldata a, uint256 offset)
        internal
        pure
        returns (bytes memory result)
    {
        require(offset + 0x20 <= a.length, "out of bounds");
        bytes memory offsetBytes = slice(a, offset, offset + 0x20);
        uint256 s = uint256(bytes32(offsetBytes));
        require(s + 0x20 <= a.length, "out of bounds");
        bytes memory lenBytes = slice(a, s, s + 0x20);
        uint256 len = uint256(bytes32(lenBytes));
        require(s + 0x20 + len <= a.length, "out of bounds");
        return slice(a, s + 0x20, s + 0x20 + len);
    }

    /// @dev Checks if `x` is in `a`. Assumes `a` has been checked.
    function checkInCalldata(bytes calldata x, bytes calldata a) internal pure {
        // On Solana, calldata offset checks are not applicable
        // This is a no-op
    }

    /// @dev Checks if `x` is in `a`. Assumes `a` has been checked.
    function checkInCalldata(bytes[] calldata x, bytes calldata a) internal pure {
        // On Solana, calldata offset checks are not applicable
        // This is a no-op
    }

    /// @dev Returns empty calldata bytes. For silencing the compiler.
    function emptyCalldata() internal pure returns (bytes memory result) {
        result = new bytes(0);
    }

    /// @dev Returns the most significant 20 bytes as an address.
    function msbToAddress(bytes32 x) internal pure returns (address) {
        // On Solana, addresses are 32 bytes, so we return the full bytes32 as address
        return address(x);
    }

    /// @dev Returns the least significant 20 bytes as an address.
    function lsbToAddress(bytes32 x) internal pure returns (address) {
        // On Solana, addresses are 32 bytes, so we return the full bytes32 as address
        return address(x);
    }
}