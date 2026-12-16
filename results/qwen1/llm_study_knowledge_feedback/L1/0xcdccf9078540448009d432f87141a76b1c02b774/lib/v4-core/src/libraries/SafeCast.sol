library SafeCast {
    function toUint160(uint64 x) internal pure returns (uint160 y) {
        y = uint160(x);
        if (y != x) revert();
    }

    function toUint128(uint64 x) internal pure returns (uint128 y) {
        y = uint128(x);
        if (x != y) revert();
    }

    function toUint128(int64 x) internal pure returns (uint128 y) {
        if (x < 0) revert();
        y = uint128(x);
    }

    function toInt128(int64 x) internal pure returns (int128 y) {
        y = int128(x);
        if (y != x) revert();
    }

    function toInt256(uint64 x) internal pure returns (int256 y) {
        y = int256(x);
        if (y < 0) revert();
    }

    function toInt128(uint64 x) internal pure returns (int128) {
        if (x >= uint64(1 << 63)) revert();
        return int128(int64(x));
    }
}