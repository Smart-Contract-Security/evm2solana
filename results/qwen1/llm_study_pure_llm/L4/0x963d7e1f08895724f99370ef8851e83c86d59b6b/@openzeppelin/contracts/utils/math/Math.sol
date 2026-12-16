// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

library Panic {
    uint256 constant DIVISION_BY_ZERO = 0x12;
    uint256 constant UNDER_OVERFLOW = 0x11;

    function panic(uint256 code) internal pure {
        if (code == DIVISION_BY_ZERO) {
            revert("Panic: division by zero");
        } else if (code == UNDER_OVERFLOW) {
            revert("Panic: underflow or overflow");
        } else {
            revert("Panic");
        }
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

    function add512(uint256 a, uint256 b) internal pure returns (uint256 high, uint256 low) {
        unchecked {
            low = a + b;
            high = low < a ? 1 : 0;
        }
    }

    function mul512(uint256 a, uint256 b) internal pure returns (uint256 high, uint256 low) {
        unchecked {
            low = a * b;
            if (a == 0 || b == 0) {
                high = 0;
            } else {
                uint256 a_lo = a & 0xFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFF;
                uint256 a_hi = a >> 128;
                uint256 b_lo = b & 0xFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFF;
                uint256 b_hi = b >> 128;

                uint256 p0 = a_lo * b_lo;
                uint256 p1 = a_lo * b_hi;
                uint256 p2 = a_hi * b_lo;
                uint256 p3 = a_hi * b_hi;

                uint256 mid = (p0 >> 128) + (p1 & 0xFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFF) + (p2 & 0xFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFF);
                high = p3 + (p1 >> 128) + (p2 >> 128) + (mid >> 128);
            }
        }
    }

    function tryAdd(uint256 a, uint256 b) internal pure returns (bool success, uint256 result) {
        unchecked {
            uint256 c = a + b;
            success = c >= a;
            result = c * SafeCast.toUint(success);
        }
    }

    function trySub(uint256 a, uint256 b) internal pure returns (bool success, uint256 result) {
        unchecked {
            uint256 c = a - b;
            success = c <= a;
            result = c * SafeCast.toUint(success);
        }
    }

    function tryMul(uint256 a, uint256 b) internal pure returns (bool success, uint256 result) {
        unchecked {
            uint256 c = a * b;
            success = (a == 0) || (c / a == b);
            result = c * SafeCast.toUint(success);
        }
    }

    function tryDiv(uint256 a, uint256 b) internal pure returns (bool success, uint256 result) {
        unchecked {
            success = b > 0;
            result = success ? a / b : 0;
        }
    }

    function tryMod(uint256 a, uint256 b) internal pure returns (bool success, uint256 result) {
        unchecked {
            success = b > 0;
            result = success ? a % b : 0;
        }
    }

    function saturatingAdd(uint256 a, uint256 b) internal pure returns (uint256) {
        (bool success, uint256 result) = tryAdd(a, b);
        return ternary(success, result, type(uint256).max);
    }

    function saturatingSub(uint256 a, uint256 b) internal pure returns (uint256) {
        (, uint256 result) = trySub(a, b);
        return result;
    }

    function saturatingMul(uint256 a, uint256 b) internal pure returns (uint256) {
        (bool success, uint256 result) = tryMul(a, b);
        return ternary(success, result, type(uint256).max);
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
        unchecked {
            return (a & b) + (a ^ b) / 2;
        }
    }

    function ceilDiv(uint256 a, uint256 b) internal pure returns (uint256) {
        if (b == 0) {
            Panic.panic(Panic.DIVISION_BY_ZERO);
        }
        unchecked {
            return SafeCast.toUint(a > 0) * ((a - 1) / b + 1);
        }
    }

    function mulmod(uint256 x, uint256 y, uint256 m) private pure returns (uint256) {
        if (m == 0) return 0;
        (uint256 high, uint256 low) = mul512(x, y);
        if (high == 0) {
            return low % m;
        }
        uint256 r = 0;
        for (uint256 i = 0; i < 256; i++) {
            if (r >= m - r) {
                r = r - (m - r);
            } else {
                r = r + r;
            }
            uint256 bit;
            if (i < 256) {
                bit = (high >> (255 - i)) & 1;
            }
            if (bit == 1) {
                if (r >= m - 1) {
                    r = r - (m - 1);
                } else {
                    r = r + 1;
                }
            }
        }
        for (uint256 i = 0; i < 256; i++) {
            if (r >= m - r) {
                r = r - (m - r);
            } else {
                r = r + r;
            }
            uint256 bit = (low >> (255 - i)) & 1;
            if (bit == 1) {
                if (r >= m - 1) {
                    r = r - (m - 1);
                } else {
                    r = r + 1;
                }
            }
        }
        return r;
    }

    function mulDiv(uint256 x, uint256 y, uint256 denominator) internal pure returns (uint256 result) {
        unchecked {
            (uint256 high, uint256 low) = mul512(x, y);

            if (high == 0) {
                return low / denominator;
            }

            if (denominator <= high) {
                Panic.panic(ternary(denominator == 0, Panic.DIVISION_BY_ZERO, Panic.UNDER_OVERFLOW));
            }

            uint256 remainder = mulmod(x, y, denominator);

            if (remainder > low) {
                high -= 1;
            }
            low -= remainder;

            uint256 twos = denominator & (0 - denominator);
            denominator = denominator / twos;
            low = low / twos;
            twos = (0 - twos) / twos + 1;

            low |= high * twos;

            uint256 inverse = (3 * denominator) ^ 2;

            inverse *= 2 - denominator * inverse;
            inverse *= 2 - denominator * inverse;
            inverse *= 2 - denominator * inverse;
            inverse *= 2 - denominator * inverse;
            inverse *= 2 - denominator * inverse;
            inverse *= 2 - denominator * inverse;

            result = low * inverse;
            return result;
        }
    }

    function mulDiv(uint256 x, uint256 y, uint256 denominator, Rounding rounding) internal pure returns (uint256) {
        return mulDiv(x, y, denominator) + SafeCast.toUint(unsignedRoundsUp(rounding) && mulmod(x, y, denominator) > 0);
    }

    function mulShr(uint256 x, uint256 y, uint8 n) internal pure returns (uint256 result) {
        unchecked {
            (uint256 high, uint256 low) = mul512(x, y);
            if (high >= 1 << n) {
                Panic.panic(Panic.UNDER_OVERFLOW);
            }
            if (n == 0) {
                return low;
            }
            return (high << (256 - n)) | (low >> n);
        }
    }

    function mulShr(uint256 x, uint256 y, uint8 n, Rounding rounding) internal pure returns (uint256) {
        return mulShr(x, y, n) + SafeCast.toUint(unsignedRoundsUp(rounding) && mulmod(x, y, 1 << n) > 0);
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
        (bool success, uint256 result) = tryModExp(b, e, m);
        if (!success) {
            Panic.panic(Panic.DIVISION_BY_ZERO);
        }
        return result;
    }

    function tryModExp(uint256 b, uint256 e, uint256 m) internal pure returns (bool success, uint256 result) {
        if (m == 0) return (false, 0);
        if (m == 1) return (true, 0);
        unchecked {
            uint256 base_val = b % m;
            uint256 exp_val = e;
            uint256 res = 1;
            while (exp_val > 0) {
                if (exp_val % 2 == 1) {
                    res = mulmod(res, base_val, m);
                }
                exp_val /= 2;
                if (exp_val > 0) {
                    base_val = mulmod(base_val, base_val, m);
                }
            }
            return (true, res);
        }
    }

    function modExp(bytes memory b, bytes memory e, bytes memory m) internal pure returns (bytes memory) {
        (bool success, bytes memory result) = tryModExp(b, e, m);
        if (!success) {
            Panic.panic(Panic.DIVISION_BY_ZERO);
        }
        return result;
    }

    function tryModExp(
        bytes memory b,
        bytes memory e,
        bytes memory m
    ) internal pure returns (bool success, bytes memory result) {
        if (_zeroBytes(m)) return (false, new bytes(0));

        uint256 mLen = m.length;
        result = new bytes(mLen);

        uint256 bVal = 0;
        for (uint256 i = 0; i < b.length && i < 32; i++) {
            bVal = (bVal << 8) | uint8(b[i]);
        }
        uint256 eVal = 0;
        for (uint256 i = 0; i < e.length && i < 32; i++) {
            eVal = (eVal << 8) | uint8(e[i]);
        }
        uint256 mVal = 0;
        for (uint256 i = 0; i < mLen && i < 32; i++) {
            mVal = (mVal << 8) | uint8(m[i]);
        }

        if (mVal == 0) return (false, result);
        if (mVal == 1) {
            for (uint256 i = 0; i < mLen; i++) {
                result[i] = 0;
            }
            return (true, result);
        }

        uint256 base_val = bVal % mVal;
        uint256 exp_val = eVal;
        uint256 res = 1;
        while (exp_val > 0) {
            if (exp_val % 2 == 1) {
                res = mulmod(res, base_val, mVal);
            }
            exp_val /= 2;
            if (exp_val > 0) {
                base_val = mulmod(base_val, base_val, mVal);
            }
        }

        for (uint256 i = 0; i < mLen; i++) {
            result[mLen - 1 - i] = bytes1(uint8(res & 0xFF));
            res >>= 8;
        }

        return (true, result);
    }

    function _zeroBytes(bytes memory buffer) private pure returns (bool) {
        for (uint256 i = 0; i < buffer.length; i++) {
            if (buffer[i] != 0) {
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
            uint256 result = sqrt(a);
            return result + SafeCast.toUint(unsignedRoundsUp(rounding) && result * result < a);
        }
    }

    function log2(uint256 x) internal pure returns (uint256 r) {
        r = SafeCast.toUint(x > 0xffffffffffffffffffffffffffffffff) << 7;
        r |= SafeCast.toUint((x >> r) > 0xffffffffffffffff) << 6;
        r |= SafeCast.toUint((x >> r) > 0xffffffff) << 5;
        r |= SafeCast.toUint((x >> r) > 0xffff) << 4;
        r |= SafeCast.toUint((x >> r) > 0xff) << 3;
        r |= SafeCast.toUint((x >> r) > 0xf) << 2;

        uint256 val = x >> r;
        uint256[16] memory table = [uint256(0), 0, 1, 1, 2, 2, 2, 2, 3, 3, 3, 3, 3, 3, 3, 3];
        r |= table[val & 0xF];
    }

    function log2(uint256 value, Rounding rounding) internal pure returns (uint256) {
        unchecked {
            uint256 result = log2(value);
            return result + SafeCast.toUint(unsignedRoundsUp(rounding) && 1 << result < value);
        }
    }

    function log10(uint256 value) internal pure returns (uint256) {
        uint256 result = 0;
        unchecked {
            if (value >= 10 ** 64) {
                value /= 10 ** 64;
                result += 64;
            }
            if (value >= 10 ** 32) {
                value /= 10 ** 32;
                result += 32;
            }
            if (value >= 10 ** 16) {
                value /= 10 ** 16;
                result += 16;
            }
            if (value >= 10 ** 8) {
                value /= 10 ** 8;
                result += 8;
            }
            if (value >= 10 ** 4) {
                value /= 10 ** 4;
                result += 4;
            }
            if (value >= 10 ** 2) {
                value /= 10 ** 2;
                result += 2;
            }
            if (value >= 10 ** 1) {
                result += 1;
            }
        }
        return result;
    }

    function log10(uint256 value, Rounding rounding) internal pure returns (uint256) {
        unchecked {
            uint256 result = log10(value);
            return result + SafeCast.toUint(unsignedRoundsUp(rounding) && 10 ** result < value);
        }
    }

    function log256(uint256 x) internal pure returns (uint256 r) {
        r = SafeCast.toUint(x > 0xffffffffffffffffffffffffffffffff) << 7;
        r |= SafeCast.toUint((x >> r) > 0xffffffffffffffff) << 6;
        r |= SafeCast.toUint((x >> r) > 0xffffffff) << 5;
        r |= SafeCast.toUint((x >> r) > 0xffff) << 4;
        return (r >> 3) | SafeCast.toUint((x >> r) > 0xff);
    }

    function log256(uint256 value, Rounding rounding) internal pure returns (uint256) {
        unchecked {
            uint256 result = log256(value);
            return result + SafeCast.toUint(unsignedRoundsUp(rounding) && 1 << (result << 3) < value);
        }
    }

    function unsignedRoundsUp(Rounding rounding) internal pure returns (bool) {
        return uint8(rounding) % 2 == 1;
    }

    function clz(uint256 x) internal pure returns (uint256) {
        return ternary(x == 0, 256, 255 - log2(x));
    }
}