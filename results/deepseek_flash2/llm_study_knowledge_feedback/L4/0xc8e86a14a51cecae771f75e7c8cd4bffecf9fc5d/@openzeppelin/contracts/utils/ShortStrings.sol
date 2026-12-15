// SPDX-License-Identifier: MIT
// OpenZeppelin Contracts (last updated v4.9.0) (utils/ShortStrings.sol)

type ShortString is bytes32;

library ShortStrings {
    bytes32 private constant _FALLBACK_SENTINEL = 0x00000000000000000000000000000000000000000000000000000000000000FF;

    function toShortString(string memory str) internal pure returns (ShortString) {
        bytes memory bstr = bytes(str);
        if (bstr.length > 31) {
            revert("StringTooLong");
        }
        bytes32 b32;
        // Copy the string data into a bytes32 (left-aligned, padded with zeros)
        for (uint256 i = 0; i < bstr.length; i++) {
            b32 |= bytes32(bytes1(bstr[i])) >> (i * 8);
        }
        return ShortString.wrap(bytes32(uint256(b32) | bstr.length));
    }

    function toString(ShortString sstr) internal pure returns (string memory) {
        uint256 len = byteLength(sstr);
        bytes32 sval = ShortString.unwrap(sstr);
        bytes memory str = new bytes(32);
        // Copy the bytes32 value into the string (left-aligned)
        for (uint256 i = 0; i < 32; i++) {
            str[i] = bytes1(sval << (i * 8));
        }
        // Truncate to actual length
        bytes memory result = new bytes(len);
        for (uint256 i = 0; i < len; i++) {
            result[i] = str[i];
        }
        return string(result);
    }

    function byteLength(ShortString sstr) internal pure returns (uint256) {
        uint256 result = uint256(ShortString.unwrap(sstr)) & 0xFF;
        if (result > 31) {
            revert("InvalidShortString");
        }
        return result;
    }

    function toShortStringWithFallback(string memory value, string storage store) internal returns (ShortString) {
        if (bytes(value).length < 32) {
            return toShortString(value);
        } else {
            store = value;
            return ShortString.wrap(_FALLBACK_SENTINEL);
        }
    }

    function toStringWithFallback(ShortString value, string storage store) internal pure returns (string memory) {
        if (ShortString.unwrap(value) != _FALLBACK_SENTINEL) {
            return toString(value);
        } else {
            return store;
        }
    }

    function byteLengthWithFallback(ShortString value, string storage store) internal view returns (uint256) {
        if (ShortString.unwrap(value) != _FALLBACK_SENTINEL) {
            return byteLength(value);
        } else {
            return bytes(store).length;
        }
    }
}