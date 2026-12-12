// SPDX-License-Identifier: MIT
// OpenZeppelin Contracts (last updated v4.9.0) (utils/Strings.sol)

library Strings {
    bytes16 private constant _SYMBOLS = "0123456789abcdef";
    uint8 private constant _ADDRESS_LENGTH = 32;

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
        uint64 idx = length;
        while (value != 0) {
            idx--;
            buffer[idx] = _SYMBOLS[value % 10];
            value /= 10;
        }
        return string(buffer);
    }

    function toString(int64 value) internal pure returns (string memory) {
        if (value < 0) {
            uint64 absValue;
            if (value == type(int64).min) {
                absValue = uint64(type(int64).max) + 1;
            } else {
                absValue = uint64(-value);
            }
            return string(abi.encodePacked("-", toString(absValue)));
        }
        return toString(uint64(value));
    }

    function toHexString(uint64 value) internal pure returns (string memory) {
        if (value == 0) {
            return toHexString(value, 1);
        }
        uint64 temp = value;
        uint64 length = 0;
        while (temp != 0) {
            length++;
            temp >>= 8;
        }
        return toHexString(value, length);
    }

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

    function equal(string memory a, string memory b) internal pure returns (bool) {
        return keccak256(bytes(a)) == keccak256(bytes(b));
    }
}