// SPDX-License-Identifier: MIT
// OpenZeppelin Contracts (last updated v5.5.0) (utils/ShortStrings.sol)

type ShortString is bytes32;

library ShortStrings {
    // Used as an identifier for strings longer than 31 bytes.
    bytes32 private constant FALLBACK_SENTINEL = 0x00000000000000000000000000000000000000000000000000000000000000FF;

    /**
     * @dev Encode a string of at most 31 chars into a `ShortString`.
     */
    function toShortString(string memory str) internal pure returns (ShortString) {
        bytes memory bstr = bytes(str);
        require(bstr.length <= 0x1f);
        bytes32 data;
        for (uint64 i = 0; i < bstr.length; i++) {
            data |= bytes32(uint256(uint8(bstr[i]))) << (8 * (31 - i));
        }
        return ShortString.wrap(data | bytes32(uint256(bstr.length)));
    }

    /**
     * @dev Decode a `ShortString` back to a "normal" string.
     */
    function toString(ShortString sstr) internal pure returns (string memory) {
        uint64 len = byteLength(sstr);
        bytes memory result = new bytes(len);
        bytes32 unwrapped = ShortString.unwrap(sstr);
        for (uint64 i = 0; i < len; i++) {
            result[i] = bytes1(uint8(uint256(unwrapped >> (8 * (31 - i)))));
        }
        return string(result);
    }

    /**
     * @dev Return the length of a `ShortString`.
     */
    function byteLength(ShortString sstr) internal pure returns (uint64) {
        uint64 result = uint64(uint256(ShortString.unwrap(sstr)) & 0xFF);
        require(result <= 0x1f);
        return result;
    }

    /**
     * @dev Encode a string into a `ShortString`, or write it to storage if it is too long.
     */
    function toShortStringWithFallback(string memory value, string storage store) internal returns (ShortString) {
        if (bytes(value).length < 0x20) {
            return toShortString(value);
        } else {
            bytes memory valBytes = bytes(value);
            bytes storage storeBytes = bytes(store);
            storeBytes.length = valBytes.length;
            for (uint64 i = 0; i < valBytes.length; i++) {
                storeBytes[i] = valBytes[i];
            }
            return ShortString.wrap(FALLBACK_SENTINEL);
        }
    }

    /**
     * @dev Decode a string that was encoded to `ShortString` or written to storage using {toShortStringWithFallback}.
     */
    function toStringWithFallback(ShortString value, string storage store) internal view returns (string memory) {
        if (ShortString.unwrap(value) != FALLBACK_SENTINEL) {
            return toString(value);
        } else {
            bytes memory result = new bytes(bytes(store).length);
            for (uint64 i = 0; i < bytes(store).length; i++) {
                result[i] = bytes(store)[i];
            }
            return string(result);
        }
    }

    /**
     * @dev Return the length of a string that was encoded to `ShortString` or written to storage using
     * {toShortStringWithFallback}.
     */
    function byteLengthWithFallback(ShortString value, string storage store) internal view returns (uint64) {
        if (ShortString.unwrap(value) != FALLBACK_SENTINEL) {
            return byteLength(value);
        } else {
            return uint64(bytes(store).length);
        }
    }
}