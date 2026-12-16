// SPDX-License-Identifier: MIT
// OpenZeppelin Contracts (last updated v4.9.0) (utils/Strings.sol)

pragma solidity ^0.8.0;

library Strings {
    bytes16 private constant _SYMBOLS = "0123456789abcdef";
    uint8 private constant _ADDRESS_LENGTH = 20;

    function log10(uint256 value) private pure returns (uint256) {
        uint256 result = 0;
        unchecked {
            if (value >= 10**64) { value /= 10**64; result += 64; }
            if (value >= 10**32) { value /= 10**32; result += 32; }
            if (value >= 10**16) { value /= 10**16; result += 16; }
            if (value >= 10**8) { value /= 10**8; result += 8; }
            if (value >= 10**4) { value /= 10**4; result += 4; }
            if (value >= 10**2) { value /= 10**2; result += 2; }
            if (value >= 10**1) { result += 1; }
        }
        return result;
    }

    function log256(uint256 value) private pure returns (uint256) {
        uint256 result = 0;
        unchecked {
            if (value >> 128 > 0) { value >>= 128; result += 16; }
            if (value >> 64 > 0) { value >>= 64; result += 8; }
            if (value >> 32 > 0) { value >>= 32; result += 4; }
            if (value >> 16 > 0) { value >>= 16; result += 2; }
            if (value >> 8 > 0) { result += 1; }
        }
        return result;
    }

    function toString(uint256 value) internal pure returns (string memory) {
        unchecked {
            if (value == 0) {
                return "0";
            }
            uint256 length = log10(value) + 1;
            bytes memory buffer = new bytes(length);
            uint256 index = length;
            while (value > 0) {
                index--;
                buffer[index] = bytes1(uint8(48 + uint256(value % 10)));
                value /= 10;
            }
            return string(buffer);
        }
    }

    function toString(int256 value) internal pure returns (string memory) {
        if (value < 0) {
            uint256 absValue;
            unchecked {
                absValue = uint256(-value);
            }
            return string(abi.encodePacked("-", toString(absValue)));
        } else {
            return toString(uint256(value));
        }
    }

    function toHexString(uint256 value) internal pure returns (string memory) {
        unchecked {
            if (value == 0) {
                return "0x00";
            }
            return toHexString(value, log256(value) + 1);
        }
    }

    function toHexString(uint256 value, uint256 length) internal pure returns (string memory) {
        bytes memory buffer = new bytes(2 * length + 2);
        buffer[0] = "0";
        buffer[1] = "x";
        for (uint256 i = 2 * length + 1; i > 1; --i) {
            buffer[i] = _SYMBOLS[value & 0xf];
            value >>= 4;
        }
        require(value == 0, "Strings: hex length insufficient");
        return string(buffer);
    }

    function toHexString(address addr) internal pure returns (string memory) {
        return toHexString(uint256(uint160(addr)), _ADDRESS_LENGTH);
    }

    function equal(string memory a, string memory b) internal pure returns (bool) {
        return keccak256(bytes(a)) == keccak256(bytes(b));
    }
}