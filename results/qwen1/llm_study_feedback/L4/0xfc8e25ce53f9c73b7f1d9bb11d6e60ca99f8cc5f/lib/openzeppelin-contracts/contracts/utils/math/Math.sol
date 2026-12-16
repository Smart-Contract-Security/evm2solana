// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

library Panic {
    uint256 constant DIVISION_BY_ZERO = 0x12;
    uint256 constant UNDER_OVERFLOW = 0x11;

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

    function add512(uint256 a, uint256 b) internal pure returns (uint256 high, uint256 low) {
        low = a + b;
        high = low < a ? 1 : 0;
    }

    function mul512(uint256 a, uint256 b) internal pure returns (uint256 high, uint256 low) {
        if (a == 0 || b == 0) {
            return (0, 0);
        }
        uint256 a_lo = a & 0xFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFF;
        uint256 a_hi = a >> 128;
        uint256 b_lo = b & 0xFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFF;
        uint256 b_hi = b >> 128;

        uint256 ll = a_lo * b_lo;
        uint256 lh = a_lo * b_hi;
        uint256 hl = a_hi * b_lo;
        uint256 hh = a_hi * b_hi;

        uint256 mid = (ll >> 128) + (lh & 0xFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFF) + (hl & 0xFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFF);
        low = (ll & 0xFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFF) | (mid << 128);
        high = hh + (lh >> 128) + (hl >> 128) + (mid >> 128);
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

    function _mulmod(uint256 a, uint256 b, uint256 m) private pure returns (uint256) {
        if (m == 0) return 0;
        (uint256 high, uint256 low) = mul512(a, b);
        if (high == 0) return low % m;
        uint256 r = 0;
        for (uint256 i = 0; i < 256; i++) {
            if (r >= m - (high >> (255 - i))) {
                r = r - m + (high >> (255 - i));
            } else {
                r = r + (high >> (255 - i));
            }
            r = (r << 1) % m;
        }
        // Simpler approach: use repeated doubling
        r = 0;
        uint256 aa = a % m;
        uint256 bb = b;
        while (bb > 0) {
            if (bb & 1 == 1) {
                r = (r + aa) % m;
            }
            aa = (aa * 2) % m;
            bb >>= 1;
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

            uint256 remainder = _mulmod(x, y, denominator);

            if (remainder > low) {
                high -= 1;
            }
            low -= remainder;

            uint256 twos = denominator & (0 - denominator);
            denominator /= twos;
            low /= twos;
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
        return mulDiv(x, y, denominator) + SafeCast.toUint(unsignedRoundsUp(rounding) && _mulmod(x, y, denominator) > 0);
    }

    function mulShr(uint256 x, uint256 y, uint8 n) internal pure returns (uint256 result) {
        unchecked {
            (uint256 high, uint256 low) = mul512(x, y);
            if (high >= 1 << n) {
                Panic.panic(Panic.UNDER_OVERFLOW);
            }
            return (high << (256 - n)) | (low >> n);
        }
    }

    function mulShr(uint256 x, uint256 y, uint8 n, Rounding rounding) internal pure returns (uint256) {
        return mulShr(x, y, n) + SafeCast.toUint(unsignedRoundsUp(rounding) && _mulmod(x, y, uint256(1) << n) > 0);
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

                (gcd, remainder) = (
                    remainder,
                    gcd - remainder * quotient
                );

                (x, y) = (
                    y,
                    x - y * int256(quotient)
                );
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
        uint256 base = b % m;
        uint256 exp = e;
        uint256 res = 1;
        while (exp > 0) {
            if (exp & 1 == 1) {
                res = _mulmod(res, base, m);
            }
            base = _mulmod(base, base, m);
            exp >>= 1;
        }
        return (true, res);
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

        // Simple big-integer modular exponentiation using byte arrays
        // Convert bytes to uint256 chunks and compute
        // For simplicity, we do a basic implementation
        uint256 baseVal = 0;
        uint256 expVal = 0;
        uint256 modVal = 0;

        uint256 bLen = b.length;
        uint256 eLen = e.length;

        // Read up to 32 bytes for each
        for (uint256 i = 0; i < bLen && i < 32; i++) {
            baseVal = (baseVal << 8) | uint8(b[bLen - 1 - i]);
        }
        // Fix: read from MSB
        baseVal = 0;
        for (uint256 i = 0; i < bLen && i < 32; i++) {
            baseVal |= uint256(uint8(b[i])) << (8 * (bLen - 1 - i));
        }
        expVal = 0;
        for (uint256 i = 0; i < eLen && i < 32; i++) {
            expVal |= uint256(uint8(e[i])) << (8 * (eLen - 1 - i));
        }
        for (uint256 i = 0; i < mLen && i < 32; i++) {
            modVal |= uint256(uint8(m[i])) << (8 * (mLen - 1 - i));
        }

        uint256 resVal = 0;
        if (modVal > 0) {
            (, resVal) = tryModExp(baseVal, expVal, modVal);
        }

        // Write result back to bytes (big-endian)
        for (uint256 i = 0; i < mLen; i++) {
            result[mLen - 1 - i] = bytes1(uint8(resVal & 0xFF));
            resVal >>= 8;
        }

        success = true;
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

        uint256 shifted = x >> r;
        uint8[16] memory table = [uint8(0), 0, 1, 1, 2, 2, 2, 2, 3, 3, 3, 3, 3, 3, 3, 3];
        r |= table[shifted & 0xF];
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
}