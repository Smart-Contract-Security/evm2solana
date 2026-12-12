// SPDX-License-Identifier: MIT
// OpenZeppelin Contracts (last updated v5.1.0) (utils/math/Math.sol)

library Panic {
    uint64 constant DIVISION_BY_ZERO = 0x12;
    uint64 constant UNDER_OVERFLOW = 0x11;

    function panic(uint64 code) internal pure {
        require(false, "panic");
    }
}

library SafeCast {
    function toUint(bool b) internal pure returns (uint64) {
        return b ? 1 : 0;
    }
}

/**
 * @dev Standard math utilities missing in the Solidity language.
 */
library Math {
    enum Rounding {
        Floor, // Toward negative infinity
        Ceil, // Toward positive infinity
        Trunc, // Toward zero
        Expand // Away from zero
    }

    /**
     * @dev Returns the addition of two unsigned integers, with an success flag (no overflow).
     */
    function tryAdd(uint64 a, uint64 b) internal pure returns (bool success, uint64 result) {
        unchecked {
            uint64 c = a + b;
            if (c < a) return (false, 0);
            return (true, c);
        }
    }

    /**
     * @dev Returns the subtraction of two unsigned integers, with an success flag (no overflow).
     */
    function trySub(uint64 a, uint64 b) internal pure returns (bool success, uint64 result) {
        unchecked {
            if (b > a) return (false, 0);
            return (true, a - b);
        }
    }

    /**
     * @dev Returns the multiplication of two unsigned integers, with an success flag (no overflow).
     */
    function tryMul(uint64 a, uint64 b) internal pure returns (bool success, uint64 result) {
        unchecked {
            if (a == 0) return (true, 0);
            uint64 c = a * b;
            if (c / a != b) return (false, 0);
            return (true, c);
        }
    }

    /**
     * @dev Returns the division of two unsigned integers, with a success flag (no division by zero).
     */
    function tryDiv(uint64 a, uint64 b) internal pure returns (bool success, uint64 result) {
        unchecked {
            if (b == 0) return (false, 0);
            return (true, a / b);
        }
    }

    /**
     * @dev Returns the remainder of dividing two unsigned integers, with a success flag (no division by zero).
     */
    function tryMod(uint64 a, uint64 b) internal pure returns (bool success, uint64 result) {
        unchecked {
            if (b == 0) return (false, 0);
            return (true, a % b);
        }
    }

    /**
     * @dev Branchless ternary evaluation for `a ? b : c`. Gas costs are constant.
     */
    function ternary(bool condition, uint64 a, uint64 b) internal pure returns (uint64) {
        unchecked {
            return b ^ ((a ^ b) * SafeCast.toUint(condition));
        }
    }

    /**
     * @dev Returns the largest of two numbers.
     */
    function max(uint64 a, uint64 b) internal pure returns (uint64) {
        return ternary(a > b, a, b);
    }

    /**
     * @dev Returns the smallest of two numbers.
     */
    function min(uint64 a, uint64 b) internal pure returns (uint64) {
        return ternary(a < b, a, b);
    }

    /**
     * @dev Returns the average of two numbers. The result is rounded towards
     * zero.
     */
    function average(uint64 a, uint64 b) internal pure returns (uint64) {
        return (a & b) + (a ^ b) / 2;
    }

    /**
     * @dev Returns the ceiling of the division of two numbers.
     */
    function ceilDiv(uint64 a, uint64 b) internal pure returns (uint64) {
        if (b == 0) {
            Panic.panic(Panic.DIVISION_BY_ZERO);
        }

        unchecked {
            return SafeCast.toUint(a > 0) * ((a - 1) / b + 1);
        }
    }

    /**
     * @dev Calculates floor(x * y / denominator) with full precision. Throws if result overflows a uint64 or
     * denominator == 0.
     */
    function mulDiv(uint64 x, uint64 y, uint64 denominator) internal pure returns (uint64 result) {
        unchecked {
            if (denominator == 0) {
                Panic.panic(Panic.DIVISION_BY_ZERO);
            }
            uint128 prod = uint128(x) * uint128(y);
            uint128 res = prod / uint128(denominator);
            if (res > type(uint64).max) {
                Panic.panic(Panic.UNDER_OVERFLOW);
            }
            return uint64(res);
        }
    }

    /**
     * @dev Calculates x * y / denominator with full precision, following the selected rounding direction.
     */
    function mulDiv(uint64 x, uint64 y, uint64 denominator, Rounding rounding) internal pure returns (uint64) {
        return mulDiv(x, y, denominator) + SafeCast.toUint(unsignedRoundsUp(rounding) && (uint128(x) * uint128(y)) % uint128(denominator) > 0);
    }

    /**
     * @dev Calculate the modular multiplicative inverse of a number in Z/nZ.
     */
    function invMod(uint64 a, uint64 n) internal pure returns (uint64) {
        unchecked {
            if (n == 0) return 0;

            uint64 remainder = a % n;
            uint64 gcd = n;

            int64 x = 0;
            int64 y = 1;

            while (remainder != 0) {
                uint64 quotient = gcd / remainder;

                (gcd, remainder) = (
                    remainder,
                    gcd - remainder * quotient
                );

                (x, y) = (
                    y,
                    x - y * int64(quotient)
                );
            }

            if (gcd != 1) return 0;
            return ternary(x < 0, n - uint64(-x), uint64(x));
        }
    }

    /**
     * @dev Variant of {invMod}. More efficient, but only works if `p` is known to be a prime greater than `2`.
     */
    function invModPrime(uint64 a, uint64 p) internal pure returns (uint64) {
        unchecked {
            return Math.modExp(a, p - 2, p);
        }
    }

    /**
     * @dev Returns the modular exponentiation of the specified base, exponent and modulus (b ** e % m)
     */
    function modExp(uint64 b, uint64 e, uint64 m) internal pure returns (uint64) {
        (bool success, uint64 res) = tryModExp(b, e, m);
        if (!success) {
            Panic.panic(Panic.DIVISION_BY_ZERO);
        }
        return res;
    }

    /**
     * @dev Returns the modular exponentiation of the specified base, exponent and modulus (b ** e % m).
     */
    function tryModExp(uint64 b, uint64 e, uint64 m) internal pure returns (bool success, uint64 res) {
        if (m == 0) return (false, 0);
        if (m == 1) return (true, 0);
        uint64 result = 1;
        uint64 base = b % m;
        uint64 exp = e;
        while (exp > 0) {
            if (exp % 2 == 1) {
                result = uint64((uint128(result) * uint128(base)) % uint128(m));
            }
            exp /= 2;
            if (exp > 0) {
                base = uint64((uint128(base) * uint128(base)) % uint128(m));
            }
        }
        return (true, result);
    }

    /**
     * @dev Variant of {modExp} that supports inputs of arbitrary length.
     */
    function modExp(bytes memory b, bytes memory e, bytes memory m) internal pure returns (bytes memory) {
        (bool success, bytes memory res) = tryModExp(b, e, m);
        if (!success) {
            Panic.panic(Panic.DIVISION_BY_ZERO);
        }
        return res;
    }

    /**
     * @dev Variant of {tryModExp} that supports inputs of arbitrary length.
     */
    function tryModExp(
        bytes memory b,
        bytes memory e,
        bytes memory m
    ) internal pure returns (bool success, bytes memory res) {
        if (_zeroBytes(m)) return (false, new bytes(0));

        uint64 mLen = uint64(m.length);
        res = new bytes(mLen);

        uint64 bVal = 0;
        uint64 eVal = 0;
        uint64 mVal = 0;

        for (uint64 i = 0; i < uint64(b.length) && i < 8; ++i) {
            bVal |= uint64(b[uint32(i)]) << (8 * i);
        }
        for (uint64 i = 0; i < uint64(e.length) && i < 8; ++i) {
            eVal |= uint64(e[uint32(i)]) << (8 * i);
        }
        for (uint64 i = 0; i < mLen && i < 8; ++i) {
            mVal |= uint64(m[uint32(i)]) << (8 * i);
        }

        (success, bVal) = tryModExp(bVal, eVal, mVal);

        for (uint64 i = 0; i < mLen; ++i) {
            res[uint32(i)] = bytes1(uint8(bVal >> (8 * i)));
        }
    }

    /**
     * @dev Returns whether the provided byte array is zero.
     */
    function _zeroBytes(bytes memory byteArray) private pure returns (bool) {
        for (uint64 i = 0; i < uint64(byteArray.length); ++i) {
            if (byteArray[uint32(i)] != 0) {
                return false;
            }
        }
        return true;
    }

    /**
     * @dev Returns the square root of a number. If the number is not a perfect square, the value is rounded
     * towards zero.
     */
    function sqrt(uint64 a) internal pure returns (uint64) {
        unchecked {
            if (a <= 1) {
                return a;
            }

            uint64 aa = a;
            uint64 xn = 1;

            if (aa >= (1 << 32)) {
                aa >>= 32;
                xn <<= 16;
            }
            if (aa >= (1 << 16)) {
                aa >>= 16;
                xn <<= 8;
            }
            if (aa >= (1 << 8)) {
                aa >>= 8;
                xn <<= 4;
            }
            if (aa >= (1 << 4)) {
                aa >>= 4;
                xn <<= 2;
            }
            if (aa >= (1 << 2)) {
                xn <<= 1;
            }

            xn = (3 * xn) >> 1;

            xn = (xn + a / xn) >> 1;
            xn = (xn + a / xn) >> 1;
            xn = (xn + a / xn) >> 1;
            xn = (xn + a / xn) >> 1;
            xn = (xn + a / xn) >> 1;
            xn = (xn + a / xn) >> 1;

            return xn - SafeCast.toUint(xn > a / xn);
        }
    }

    /**
     * @dev Calculates sqrt(a), following the selected rounding direction.
     */
    function sqrt(uint64 a, Rounding rounding) internal pure returns (uint64) {
        unchecked {
            uint64 res = sqrt(a);
            return res + SafeCast.toUint(unsignedRoundsUp(rounding) && res * res < a);
        }
    }

    /**
     * @dev Return the log in base 2 of a positive value rounded towards zero.
     * Returns 0 if given 0.
     */
    function log2(uint64 value) internal pure returns (uint64) {
        uint64 res = 0;
        uint64 exp;
        unchecked {
            exp = 32 * SafeCast.toUint(value > (1 << 32) - 1);
            value >>= exp;
            res += exp;

            exp = 16 * SafeCast.toUint(value > (1 << 16) - 1);
            value >>= exp;
            res += exp;

            exp = 8 * SafeCast.toUint(value > (1 << 8) - 1);
            value >>= exp;
            res += exp;

            exp = 4 * SafeCast.toUint(value > (1 << 4) - 1);
            value >>= exp;
            res += exp;

            exp = 2 * SafeCast.toUint(value > (1 << 2) - 1);
            value >>= exp;
            res += exp;

            res += SafeCast.toUint(value > 1);
        }
        return res;
    }

    /**
     * @dev Return the log in base 2, following the selected rounding direction, of a positive value.
     * Returns 0 if given 0.
     */
    function log2(uint64 value, Rounding rounding) internal pure returns (uint64) {
        unchecked {
            uint64 res = log2(value);
            return res + SafeCast.toUint(unsignedRoundsUp(rounding) && 1 << res < value);
        }
    }

    /**
     * @dev Return the log in base 10 of a positive value rounded towards zero.
     * Returns 0 if given 0.
     */
    function log10(uint64 value) internal pure returns (uint64) {
        uint64 res = 0;
        unchecked {
            if (value >= 10 ** 16) {
                value /= 10 ** 16;
                res += 16;
            }
            if (value >= 10 ** 8) {
                value /= 10 ** 8;
                res += 8;
            }
            if (value >= 10 ** 4) {
                value /= 10 ** 4;
                res += 4;
            }
            if (value >= 10 ** 2) {
                value /= 10 ** 2;
                res += 2;
            }
            if (value >= 10 ** 1) {
                res += 1;
            }
        }
        return res;
    }

    /**
     * @dev Return the log in base 10, following the selected rounding direction, of a positive value.
     * Returns 0 if given 0.
     */
    function log10(uint64 value, Rounding rounding) internal pure returns (uint64) {
        unchecked {
            uint64 res = log10(value);
            return res + SafeCast.toUint(unsignedRoundsUp(rounding) && 10 ** res < value);
        }
    }

    /**
     * @dev Return the log in base 256 of a positive value rounded towards zero.
     * Returns 0 if given 0.
     */
    function log256(uint64 value) internal pure returns (uint64) {
        uint64 res = 0;
        uint64 isGt;
        unchecked {
            isGt = SafeCast.toUint(value > (1 << 32) - 1);
            value >>= isGt * 32;
            res += isGt * 4;

            isGt = SafeCast.toUint(value > (1 << 16) - 1);
            value >>= isGt * 16;
            res += isGt * 2;

            res += SafeCast.toUint(value > (1 << 8) - 1);
        }
        return res;
    }

    /**
     * @dev Return the log in base 256, following the selected rounding direction, of a positive value.
     * Returns 0 if given 0.
     */
    function log256(uint64 value, Rounding rounding) internal pure returns (uint64) {
        unchecked {
            uint64 res = log256(value);
            return res + SafeCast.toUint(unsignedRoundsUp(rounding) && 1 << (res << 3) < value);
        }
    }

    /**
     * @dev Returns whether a provided rounding mode is considered rounding up for unsigned integers.
     */
    function unsignedRoundsUp(Rounding rounding) internal pure returns (bool) {
        return uint8(rounding) % 2 == 1;
    }
}