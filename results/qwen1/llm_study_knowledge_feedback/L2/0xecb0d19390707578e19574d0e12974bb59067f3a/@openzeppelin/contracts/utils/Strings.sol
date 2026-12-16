library Math {
    function log10(uint64 value) internal pure returns (uint64) {
        uint64 result = 0;
        while (value >= 10) {
            value /= 10;
            result++;
        }
        return result;
    }

    function log256(uint64 value) internal pure returns (uint64) {
        uint64 result = 0;
        while (value >= 256) {
            value >>= 8;
            result++;
        }
        return result;
    }
}

library SignedMath {
    function abs(int64 value) internal pure returns (uint64) {
        if (value < 0) {
            return uint64(-value);
        }
        return uint64(value);
    }
}

library Strings {
    bytes16 private constant _SYMBOLS = "0123456789abcdef";
    uint8 private constant _ADDRESS_LENGTH = 32;

    function toString(uint64 value) internal pure returns (string memory) {
        uint64 length = Math.log10(value) + 1;
        bytes memory buffer = new bytes(length);
        uint64 temp = value;
        for (uint64 i = length; i > 0; i--) {
            buffer[i - 1] = _SYMBOLS[temp % 10];
            temp /= 10;
        }
        return string(buffer);
    }

    function toString(int64 value) internal pure returns (string memory) {
        if (value < 0) {
            return string(abi.encodePacked("-", toString(SignedMath.abs(value))));
        }
        return toString(SignedMath.abs(value));
    }

    function toHexString(uint64 value) internal pure returns (string memory) {
        return toHexString(value, Math.log256(value) + 1);
    }

    function toHexString(uint64 value, uint64 length) internal pure returns (string memory) {
        bytes memory buffer = new bytes(2 * length + 2);
        buffer[0] = "0";
        buffer[1] = "x";
        for (uint64 i = 2 * length + 1; i > 1; --i) {
            buffer[i] = _SYMBOLS[value & 0xf];
            value >>= 4;
        }
        require(value == 0);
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