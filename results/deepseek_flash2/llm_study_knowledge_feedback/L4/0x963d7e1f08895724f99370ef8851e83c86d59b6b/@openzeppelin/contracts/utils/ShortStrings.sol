// SPDX-License-Identifier: MIT
// OpenZeppelin Contracts (last updated v5.5.0) (utils/ShortStrings.sol)

type ShortString is bytes32;

library ShortStrings {
    bytes32 private constant FALLBACK_SENTINEL = 0x00000000000000000000000000000000000000000000000000000000000000FF;

    function toShortString(string memory str) internal pure returns (ShortString) {
        bytes memory bstr = bytes(str);
        if (bstr.length > 0x1f) {
            revert("StringTooLong");
        }
        bytes32 bstr32;
        // Copy the string data into a bytes32
        for (uint256 i = 0; i < bstr.length; i++) {
            bstr32 |= bytes32(uint256(uint8(bstr[i])) << (8 * (31 - i)));
        }
        return ShortString.wrap(bytes32(uint256(bstr32) | bstr.length));
    }

    function toString(ShortString sstr) internal pure returns (string memory) {
        uint256 len = byteLength(sstr);
        bytes memory str = new bytes(0x20);
        bytes32 sstrValue = ShortString.unwrap(sstr);
        // Copy the bytes32 value into the string
        for (uint256 i = 0; i < 32; i++) {
            str[i] = bytes1(sstrValue[i]);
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
        if (result > 0x1f) {
            revert("InvalidShortString");
        }
        return result;
    }

    function toShortStringWithFallback(string memory value, string memory store) internal returns (ShortString) {
        if (bytes(value).length < 0x20) {
            return toShortString(value);
        } else {
            store = value;
            return ShortString.wrap(FALLBACK_SENTINEL);
        }
    }

    function toStringWithFallback(ShortString value, string memory store) internal pure returns (string memory) {
        if (ShortString.unwrap(value) != FALLBACK_SENTINEL) {
            return toString(value);
        } else {
            return store;
        }
    }

    function byteLengthWithFallback(ShortString value, string memory store) internal view returns (uint256) {
        if (ShortString.unwrap(value) != FALLBACK_SENTINEL) {
            return byteLength(value);
        } else {
            return bytes(store).length;
        }
    }
}