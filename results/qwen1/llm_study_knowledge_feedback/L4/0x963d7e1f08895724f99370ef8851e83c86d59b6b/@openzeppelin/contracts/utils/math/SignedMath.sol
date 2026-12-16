library SafeCast {
    function toUint(bool value) internal pure returns (uint64) {
        return value ? 1 : 0;
    }
}

library SignedMath {
    function ternary(bool condition, int64 a, int64 b) internal pure returns (int64) {
        unchecked {
            return b ^ ((a ^ b) * int64(SafeCast.toUint(condition)));
        }
    }

    function max(int64 a, int64 b) internal pure returns (int64) {
        return ternary(a > b, a, b);
    }

    function min(int64 a, int64 b) internal pure returns (int64) {
        return ternary(a < b, a, b);
    }

    function average(int64 a, int64 b) internal pure returns (int64) {
        int64 x = (a & b) + ((a ^ b) >> 1);
        return x + (int64(uint64(x) >> 63) & (a ^ b));
    }

    function abs(int64 n) internal pure returns (uint64) {
        unchecked {
            int64 mask = n >> 63;
            return uint64((n + mask) ^ mask);
        }
    }
}