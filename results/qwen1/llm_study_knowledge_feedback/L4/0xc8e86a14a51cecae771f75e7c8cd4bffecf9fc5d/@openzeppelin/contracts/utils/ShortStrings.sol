type ShortString is bytes32;

library ShortStrings {
    bytes32 private constant _FALLBACK_SENTINEL = 0x00000000000000000000000000000000000000000000000000000000000000FF;

    function toShortString(string memory str) internal pure returns (ShortString) {
        bytes memory bstr = bytes(str);
        require(bstr.length <= 31);
        bytes32 val;
        for (uint64 i = 0; i < bstr.length; i++) {
            val |= bytes32(uint256(uint8(bstr[i]))) << (8 * (31 - i));
        }
        return ShortString.wrap(val | bytes32(uint256(bstr.length)));
    }

    function toString(ShortString sstr) internal pure returns (string memory) {
        uint64 len = byteLength(sstr);
        bytes memory result = new bytes(len);
        bytes32 unwrapped = ShortString.unwrap(sstr);
        for (uint64 i = 0; i < len; i++) {
            result[i] = bytes1(uint8(uint256(unwrapped >> (8 * (31 - i)))));
        }
        return string(result);
    }

    function byteLength(ShortString sstr) internal pure returns (uint64) {
        uint64 result = uint64(uint256(ShortString.unwrap(sstr)) & 0xFF);
        require(result <= 31);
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

    function toStringWithFallback(ShortString value, string storage store) internal view returns (string memory) {
        if (ShortString.unwrap(value) != _FALLBACK_SENTINEL) {
            return toString(value);
        } else {
            return store;
        }
    }

    function byteLengthWithFallback(ShortString value, string storage store) internal view returns (uint64) {
        if (ShortString.unwrap(value) != _FALLBACK_SENTINEL) {
            return byteLength(value);
        } else {
            return uint64(bytes(store).length);
        }
    }
}