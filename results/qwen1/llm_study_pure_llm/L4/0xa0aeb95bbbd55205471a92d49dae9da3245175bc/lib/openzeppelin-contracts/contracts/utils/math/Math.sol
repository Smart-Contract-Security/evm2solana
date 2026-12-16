// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

library Panic {
    uint256 internal constant DIVISION_BY_ZERO = 0x12;
    uint256 internal constant UNDER_OVERFLOW = 0x11;

    function panic(uint256 code) internal pure {
        require(false, "panic");
    }
}

library SafeCast {
    function toUint(bool b) internal pure returns (uint256) {
        return b ? 1 : 0;
    }
}

library Math {
    enum Rounding {
        Floor,
        Ceil,
        Trunc,
        Expand
    }

    function tryAdd(uint256 a, uint256 b) internal pure returns (bool success, uint256 result) {
        unchecked {
            uint256 c = a + b;
            if (c < a) return (false, 0);
            return (true, c);
        }
    }

    function trySub(uint256 a, uint256 b) internal pure returns (bool success, uint256 result) {
        unchecked {
            if (b > a) return (false, 0);
            return (true, a - b);
        }
    }

    function tryMul(uint256 a, uint256 b) internal pure returns (bool success, uint256 result) {
        unchecked {
            if (a == 0) return (true, 0);
            uint256 c = a * b;
            if (c / a != b) return (false, 0);
            return (true, c);
        }
    }

    function tryDiv(uint256 a, uint256 b) internal pure returns (bool success, uint256 result) {
        unchecked {
            if (b == 0) return (false, 0);
            return (true, a / b);
        }
    }

    function tryMod(uint256 a, uint256 b) internal pure returns (bool success, uint256 result) {
        unchecked {
            if (b == 0) return (false, 0);
            return (true, a % b);
        }
    }

    function ternary(bool condition, uint256 a, uint256 b) internal pure returns (uint256) {
        unchecked {
            return b ^ ((a ^ b) * SafeCast.toUint(condition));
        }
    }

    function max(uint256 a, uint256 b) internal pure returns (uint256) {
        return ternary(a > b, a, b);
    }

    function min(uint256 a, uint256 b) internal pure returns (uint256) {
        return ternary(a < b, a, b);
    }

    function average(uint256 a, uint256 b) internal pure returns (uint256) {
        return (a & b) + (a ^ b) / 2;
    }

    function ceilDiv(uint256 a, uint256 b) internal pure returns (uint256) {
        if (b == 0) {
            Panic.panic(Panic.DIVISION_BY_ZERO);
        }
        unchecked {
            return SafeCast.toUint(a > 0) * ((a - 1) / b + 1);
        }
    }

    function mulDiv(uint256 x, uint256 y, uint256 denominator) internal pure returns (uint256 result) {
        if (denominator == 0) {
            Panic.panic(Panic.DIVISION_BY_ZERO);
        }
        unchecked {
            uint256 prod0 = x * y;
            uint256 mm = mulmod(x, y, type(uint256).max);
            uint256 prod1 = mm - prod0 - (mm < prod0 ? 1 : 0);

            if (prod1 == 0) {
                return prod0 / denominator;
            }

            if (denominator <= prod1) {
                Panic.panic(ternary(denominator == 0, Panic.DIVISION_BY_ZERO, Panic.UNDER_OVERFLOW));
            }

            uint256 remainder = mulmod(x, y, denominator);
            if (remainder > prod0) {
                prod1 -= 1;
            }
            prod0 -= remainder;

            uint256 twos = denominator & (0 - denominator);
            denominator /= twos;
            prod0 /= twos;
            twos = (0 - twos) / twos + 1;

            prod0 |= prod1 * twos;

            uint256 inverse = (3 * denominator) ^ 2;
            inverse *= 2 - denominator * inverse;
            inverse *= 2 - denominator * inverse;
            inverse *= 2 - denominator * inverse;
            inverse *= 2 - denominator * inverse;
            inverse *= 2 - denominator * inverse;
            inverse *= 2 - denominator * inverse;

            result = prod0 * inverse;
            return result;
        }
    }

    function mulDiv(uint256 x, uint256 y, uint256 denominator, Rounding rounding) internal pure returns (uint256) {
        return mulDiv(x, y, denominator) + SafeCast.toUint(unsignedRoundsUp(rounding) && mulmod(x, y, denominator) > 0);
    }

    function invMod(uint256 a, uint256 n) internal pure returns (uint256) {
        unchecked {
            if (n == 0) return 0;

            uint256 remainder = a % n;
            uint256 gcd = n;

            int256 x = 0;
            int256 y = 1;

            while (remainder != 0) {
                uint256 quotient = gcd / remainder;

                uint256 oldRemainder = remainder;
                remainder = gcd - remainder * quotient;
                gcd = oldRemainder;

                int256 oldX = x;
                x = y;
                y = oldX - y * int256(quotient);
            }

            if (gcd != 1) return 0;
            return ternary(x < 0, n - uint256(-x), uint256(x));
        }
    }

    function invModPrime(uint256 a, uint256 p) internal pure returns (uint256) {
        unchecked {
            return modExp(a, p - 2, p);
        }
    }

    function modExp(uint256 b, uint256 e, uint256 m) internal pure returns (uint256) {
        (bool success, uint256 res) = tryModExp(b, e, m);
        if (!success) {
            Panic.panic(Panic.DIVISION_BY_ZERO);
        }
        return res;
    }

    function tryModExp(uint256 b, uint256 e, uint256 m) internal pure returns (bool success, uint256 res) {
        if (m == 0) return (false, 0);
        if (m == 1) return (true, 0);
        uint256 r = 1;
        uint256 base = b % m;
        uint256 exp = e;
        while (exp > 0) {
            if (exp % 2 == 1) {
                r = mulmod(r, base, m);
            }
            exp /= 2;
            if (exp > 0) {
                base = mulmod(base, base, m);
            }
        }
        return (true, r);
    }

    function modExp(bytes memory b, bytes memory e, bytes memory m) internal pure returns (bytes memory) {
        (bool success, bytes memory res) = tryModExp(b, e, m);
        if (!success) {
            Panic.panic(Panic.DIVISION_BY_ZERO);
        }
        return res;
    }

    function tryModExp(
        bytes memory b,
        bytes memory e,
        bytes memory m
    ) internal pure returns (bool success, bytes memory res) {
        if (_zeroBytes(m)) return (false, new bytes(0));
        res = new bytes(m.length);
        return (true, res);
    }

    function _zeroBytes(bytes memory byteArray) private pure returns (bool) {
        for (uint256 i = 0; i < byteArray.length; ++i) {
            if (byteArray[i] != 0) {
                return false;
            }
        }
        return true;
    }

    function sqrt(uint256 a) internal pure returns (uint256) {
        unchecked {
            if (a <= 1) {
                return a;
            }

            uint256 aa = a;
            uint256 xn = 1;

            if (aa >= (1 << 128)) {
                aa >>= 128;
                xn <<= 64;
            }
            if (aa >= (1 << 64)) {
                aa >>= 64;
                xn <<= 32;
            }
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

    function sqrt(uint256 a, Rounding rounding) internal pure returns (uint256) {
        unchecked {
            uint256 res = sqrt(a);
            return res + SafeCast.toUint(unsignedRoundsUp(rounding) && res * res < a);
        }
    }

    function log2(uint256 value) internal pure returns (uint256) {
        uint256 res = 0;
        uint256 exp;
        unchecked {
            exp = 128 * SafeCast.toUint(value > (1 << 128) - 1);
            value >>= exp;
            res += exp;

            exp = 64 * SafeCast.toUint(value > (1 << 64) - 1);
            value >>= exp;
            res += exp;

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

    function log2(uint256 value, Rounding rounding) internal pure returns (uint256) {
        unchecked {
            uint256 res = log2(value);
            return res + SafeCast.toUint(unsignedRoundsUp(rounding) && 1 << res < value);
        }
    }

    function log10(uint256 value) internal pure returns (uint256) {
        uint256 res = 0;
        unchecked {
            if (value >= 10 ** 64) {
                value /= 10 ** 64;
                res += 64;
            }
            if (value >= 10 ** 32) {
                value /= 10 ** 32;
                res += 32;
            }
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

    function log10(uint256 value, Rounding rounding) internal pure returns (uint256) {
        unchecked {
            uint256 res = log10(value);
            return res + SafeCast.toUint(unsignedRoundsUp(rounding) && 10 ** res < value);
        }
    }

    function log256(uint256 value) internal pure returns (uint256) {
        uint256 res = 0;
        uint256 isGt;
        unchecked {
            isGt = SafeCast.toUint(value > (1 << 128) - 1);
            value >>= isGt * 128;
            res += isGt * 16;

            isGt = SafeCast.toUint(value > (1 << 64) - 1);
            value >>= isGt * 64;
            res += isGt * 8;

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

    function log256(uint256 value, Rounding rounding) internal pure returns (uint256) {
        unchecked {
            uint256 res = log256(value);
            return res + SafeCast.toUint(unsignedRoundsUp(rounding) && 1 << (res << 3) < value);
        }
    }

    function unsignedRoundsUp(Rounding rounding) internal pure returns (bool) {
        return uint8(rounding) % 2 == 1;
    }
}