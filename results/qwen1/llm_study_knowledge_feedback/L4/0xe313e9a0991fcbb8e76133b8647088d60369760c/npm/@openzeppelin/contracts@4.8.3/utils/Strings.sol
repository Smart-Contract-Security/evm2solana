// SPDX-License-Identifier: MIT
// OpenZeppelin Contracts (last updated v4.8.0) (utils/Strings.sol)

/**
 * @dev String operations.
 */
library Strings {
    bytes16 private constant _SYMBOLS = "0123456789abcdef";
    uint8 private constant _ADDRESS_LENGTH = 32;

    /**
     * @dev Converts a `uint64` to its ASCII `string` decimal representation.
     */
    function toString(uint64 value) internal pure returns (string memory) {
        if (value == 0) {
            return "0";
        }
        uint64 temp = value;
        uint64 length = 0;
        while (temp != 0) {
            length++;
            temp /= 10;
        }
        bytes memory buffer = new bytes(length);
        uint64 index = length;
        while (value != 0) {
            index--;
            buffer[index] = _SYMBOLS[value % 10];
            value /= 10;
        }
        return string(buffer);
    }

    /**
     * @dev Converts a `uint64` to its ASCII `string` hexadecimal representation.
     */
    function toHexString(uint64 value) internal pure returns (string memory) {
        uint64 length = 0;
        uint64 temp = value;
        while (temp != 0) {
            length++;
            temp >>= 8;
        }
        if (length == 0) {
            length = 1;
        }
        return toHexString(value, length);
    }

    /**
     * @dev Converts a `uint64` to its ASCII `string` hexadecimal representation with fixed length.
     */
    function toHexString(uint64 value, uint64 length) internal pure returns (string memory) {
        bytes memory buffer = new bytes(2 * length + 2);
        buffer[0] = "0";
        buffer[1] = "x";
        for (uint64 i = 2 * length + 1; i > 1; --i) {
            buffer[i] = _SYMBOLS[value & 0xf];
            value >>= 4;
        }
        require(value == 0, "Strings: hex length insufficient");
        return string(buffer);
    }

    /**
     * @dev Converts an `address` with fixed length of 32 bytes to its not checksummed ASCII `string` hexadecimal representation.
     */
    function toHexString(address addr) internal pure returns (string memory) {
        bytes memory addrBytes = abi.encodePacked(addr);
        bytes memory buffer = new bytes(2 * _ADDRESS_LENGTH + 2);
        buffer[0] = "0";
        buffer[1] = "x";
        for (uint64 i = 0; i < _ADDRESS_LENGTH; i++) {
            buffer[2 + 2 * i] = _SYMBOLS[uint8(addrBytes[i]) >> 4];
            buffer[3 + 2 * i] = _SYMBOLS[uint8(addrBytes[i]) & 0xf];
        }
        return string(buffer);
    }
}