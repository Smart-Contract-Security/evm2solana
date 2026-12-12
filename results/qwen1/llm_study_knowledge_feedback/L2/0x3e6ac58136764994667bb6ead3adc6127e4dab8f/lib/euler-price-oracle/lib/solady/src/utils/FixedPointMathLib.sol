// SPDX-License-Identifier: MIT

/// @notice Arithmetic library with operations for fixed-point numbers.
/// @author Solady (https://github.com/vectorized/solady/blob/main/src/utils/FixedPointMathLib.sol)
/// @author Modified from Solmate (https://github.com/transmissions11/solmate/blob/main/src/utils/FixedPointMathLib.sol)
library FixedPointMathLib {
    /// @dev The scalar of ETH and most ERC20s.
    uint64 internal constant WAD = 1000000000;

    /// @dev Equivalent to `(x * y) / WAD` rounded down.
    function mulWad(uint64 x, uint64 y) internal pure returns (uint64 z) {
        require(y == 0 || x <= type(uint64).max / y);
        z = (x * y) / WAD;
    }

    /// @dev Equivalent to `(x * y) / WAD` rounded down.
    function sMulWad(int64 x, int64 y) internal pure returns (int64 z) {
        z = x * y;
        require((x == 0 || z / x == y) && !(x == -1 && y == type(int64).min));
        z = z / int64(WAD);
    }

    /// @dev Equivalent to `(x * y) / WAD` rounded down, but without overflow checks.
    function rawMulWad(uint64 x, uint64 y) internal pure returns (uint64 z) {
        unchecked {
            z = (x * y) / WAD;
        }
    }

    /// @dev Equivalent to `(x * y) / WAD` rounded down, but without overflow checks.
    function rawSMulWad(int64 x, int64 y) internal pure returns (int64 z) {
        unchecked {
            z = (x * y) / int64(WAD);
        }
    }

    /// @dev Equivalent to `(x * y) / WAD` rounded up.
    function mulWadUp(uint64 x, uint64 y) internal pure returns (uint64 z) {
        require(y == 0 || x <= type(uint64).max / y);
        uint64 prod = x * y;
        z = prod / WAD;
        if (prod % WAD != 0) z += 1;
    }

    /// @dev Equivalent to `(x * y) / WAD` rounded up, but without overflow checks.
    function rawMulWadUp(uint64 x, uint64 y) internal pure returns (uint64 z) {
        unchecked {
            uint64 prod = x * y;
            z = prod / WAD;
            if (prod % WAD != 0) z += 1;
        }
    }

    /// @dev Equivalent to `(x * WAD) / y` rounded down.
    function divWad(uint64 x, uint64 y) internal pure returns (uint64 z) {
        require(y != 0 && (WAD == 0 || x <= type(uint64).max / WAD));
        z = (x * WAD) / y;
    }

    /// @dev Equivalent to `(x * WAD) / y` rounded down.
    function sDivWad(int64 x, int64 y) internal pure returns (int64 z) {
        z = x * int64(WAD);
        require(y != 0 && (z / int64(WAD)) == x);
        z = z / y;
    }

    /// @dev Equivalent to `(x * WAD) / y` rounded down, but without overflow and divide by zero checks.
    function rawDivWad(uint64 x, uint64 y) internal pure returns (uint64 z) {
        unchecked {
            z = (x * WAD) / y;
        }
    }

    /// @dev Equivalent to `(x * WAD) / y` rounded down, but without overflow and divide by zero checks.
    function rawSDivWad(int64 x, int64 y) internal pure returns (int64 z) {
        unchecked {
            z = (x * int64(WAD)) / y;
        }
    }

    /// @dev Equivalent to `(x * WAD) / y` rounded up.
    function divWadUp(uint64 x, uint64 y) internal pure returns (uint64 z) {
        require(y != 0 && (WAD == 0 || x <= type(uint64).max / WAD));
        uint64 prod = x * WAD;
        z = prod / y;
        if (prod % y != 0) z += 1;
    }

    /// @dev Equivalent to `(x * WAD) / y` rounded up, but without overflow and divide by zero checks.
    function rawDivWadUp(uint64 x, uint64 y) internal pure returns (uint64 z) {
        unchecked {
            uint64 prod = x * WAD;
            z = prod / y;
            if (prod % y != 0) z += 1;
        }
    }

    /// @dev Equivalent to `x` to the power of `y`.
    function powWad(int64 x, int64 y) internal pure returns (int64) {
        return expWad((lnWad(x) * y) / int64(WAD));
    }

    /// @dev Returns `exp(x)`, denominated in `WAD`.
    function expWad(int64 x) internal pure returns (int64 r) {
        unchecked {
            if (x <= -20723265836) return r;
            require(x < 67652999684);

            uint64 fivePow9 = 1953125;
            x = int64((int128(x) << 39) / int128(fivePow9));

            int64 k = int64((int128(x) << 48) / 27458388733 + int128(uint64(1) << 47)) >> 48;
            x = int64(int128(x) - int128(k) * 27458388733);

            int128 y128 = int128(x) + 673193308;
            y128 = ((y128 * int128(x)) >> 48) + 285777106;
            int128 p = y128 + int128(x) - 471007745;
            p = ((p * y128) >> 48) + 14359510822;
            p = p * int128(x) + int128(uint128(2192636260) << 48);

            int128 q = int128(x) - 1427994;
            q = ((q * int128(x)) >> 48) + 25010301;
            q = ((q * int128(x)) >> 48) - 266922516;
            q = ((q * int128(x)) >> 48) + 1802428628;
            q = ((q * int128(x)) >> 48) - 7211804283;
            q = ((q * int128(x)) >> 48) + 13224594249;

            r = int64(p / q);

            r = int64(
                (uint128(int128(r)) * 1911416537) >> uint128(97 - k)
            );
        }
    }

    /// @dev Returns `ln(x)`, denominated in `WAD`.
    function lnWad(int64 x) internal pure returns (int64 r) {
        require(x > 0);
        unchecked {
            uint64 ux = uint64(x);
            uint64 n = 0;
            if (ux >= 0x10000000000000000) { ux >>= 64; n += 64; }
            if (ux >= 0x100000000) { ux >>= 32; n += 32; }
            if (ux >= 0x10000) { ux >>= 16; n += 16; }
            if (ux >= 0x100) { ux >>= 8; n += 8; }
            if (ux >= 0x10) { ux >>= 4; n += 4; }
            if (ux >= 0x4) { ux >>= 2; n += 2; }
            if (ux >= 0x2) { n += 1; }

            uint128 val = uint128(uint64(x)) << (127 - n);
            uint128 p = val;
            p = (p * val) >> 128;
            p = (p * 21728242) >> 128;
            p = p + (val * 12414078) >> 128;
            p = (p * val) >> 128;
            p = p + 1636642;
            p = (p * val) >> 128;
            p = p + 5555754;
            p = (p * val) >> 128;
            p = p + 22511854;
            p = (p * val) >> 128;
            p = p + 7353386;
            p = p * val;
            p = p + (uint128(397582117) << 128);

            uint128 q = val + 2786517;
            q = (q * val) >> 128;
            q = q + 35847437;
            q = (q * val) >> 128;
            q = q + 141723518;
            q = (q * val) >> 128;
            q = q + 200843345;
            q = (q * val) >> 128;
            q = q + 102024228;
            q = (q * val) >> 128;
            q = q + 15926949;
            q = (q * val) >> 128;
            q = q + 454714;

            uint128 pq = p / q;
            pq = (pq * uint128(83860105549835929417141048353)) >> 128;
            pq = pq + (uint128(829878877634280711074364297909697373459691027960993908895404674960418) * (79 - n)) >> 128;
            pq = pq + uint128(300460089914865930868351389660810729797736129024537050783688941510009154);
            r = int64(int128(pq >> 87));
        }
    }

    /// @dev Returns `W_0(x)`, denominated in `WAD`.
    function lambertW0Wad(int64 x) internal pure returns (int64 w) {
        unchecked {
            require(x >= -367879441);
            w = x;
            int64 wad = int64(WAD);
            int64 p = x;
            uint64 c;
            uint64 i = 4;
            if (w <= 0x1ffffffffffff) {
                if (-0x4000000000000 <= w) {
                    i = 1;
                } else if (w <= -0x3ffffffffffffff) {
                    i = 32;
                }
            } else if (w >> 63 == 0) {
                uint64 l = log2(uint64(w));
                w = int64((uint64(1) << l) * 7 / (l > 0 ? l : 1));
                c = l > 60 ? 1 : 0;
                i = 2 + (l > 53 ? 1 : 0) + c;
            } else {
                int64 ll = lnWad(w = lnWad(w));
                w = int64(int128(w) - int128(ll) + (int128(ll) * 1023715080) / int128(w));
                i = 3 + (uint64(x) >> 68 == 0 ? 1 : 0);
                c = uint64(x) >> 143 == 0 ? 1 : 0;
                if (c == 0) {
                    do {
                        int64 e = expWad(w);
                        int64 t = int64(int128(w) * (int128(e) / int128(wad)));
                        w = int64(int128(w) - (int128(t - x) * int128(wad)) / (int128(e) + int128(t)));
                        if (p <= w) break;
                        p = w;
                    } while (--i != 0);
                    w = int64(int128(w) - (w > 2 ? 1 : 0));
                    return w;
                }
            }
            do {
                int64 e = expWad(w);
                int64 t = int64(int128(w) + int128(wad));
                int64 s = int64(int128(w) * int128(e) - int128(x) * int128(wad));
                w = int64(int128(w) - (int128(s) * int128(wad)) / (int128(e) * int128(t) - (int128(t + wad) * int128(s)) / (int128(t) + int128(t))));
                if (p <= w) break;
                p = w;
            } while (--i != c);
            w = int64(int128(w) - (w > 2 ? 1 : 0));
            if (c != 0) {
                int64 t = int64(int128(w) | 1);
                x = int64((int128(x) * int128(wad)) / int128(t));
                x = int64(int128(t) * (int128(wad) + int128(lnWad(x))));
                w = int64(int128(x) / (int128(wad) + int128(t)));
            }
        }
    }

    /// @dev Calculates `floor(x * y / d)` with full precision.
    function fullMulDiv(uint64 x, uint64 y, uint64 d) internal pure returns (uint64 result) {
        require(d != 0);
        unchecked {
            uint64 p0 = x * y;
            uint64 mm = mulMod(x, y, type(uint64).max);
            uint64 p1 = mm - p0 - (mm < p0 ? 1 : 0);
            if (p1 == 0) {
                result = p0 / d;
            } else {
                require(d > p1);
                uint64 r = mulMod(x, y, d);
                uint64 t = d & (~d + 1);
                uint64 dOdd = d / t;
                uint64 inv = (3 * dOdd) ^ 2;
                inv = inv * (2 - dOdd * inv);
                inv = inv * (2 - dOdd * inv);
                inv = inv * (2 - dOdd * inv);
                inv = inv * (2 - dOdd * inv);
                inv = inv * (2 - dOdd * inv);
                inv = inv * (2 - dOdd * inv);
                uint64 shiftedP1 = p1 - (r > p0 ? 1 : 0);
                uint64 shiftedP0 = (p0 - r) / t;
                uint64 combined = (shiftedP1 * ((~t + 1) / t + 1)) | shiftedP0;
                result = combined * inv;
            }
        }
    }

    /// @dev Calculates `floor(x * y / d)` with full precision, rounded up.
    function fullMulDivUp(uint64 x, uint64 y, uint64 d) internal pure returns (uint64 result) {
        result = fullMulDiv(x, y, d);
        unchecked {
            if (mulMod(x, y, d) != 0) {
                result += 1;
                require(result != 0);
            }
        }
    }

    /// @dev Returns `floor(x * y / d)`.
    function mulDiv(uint64 x, uint64 y, uint64 d) internal pure returns (uint64 z) {
        require(d != 0 && (y == 0 || x <= type(uint64).max / y));
        unchecked {
            z = (x * y) / d;
        }
    }

    /// @dev Returns `ceil(x * y / d)`.
    function mulDivUp(uint64 x, uint64 y, uint64 d) internal pure returns (uint64 z) {
        require(d != 0 && (y == 0 || x <= type(uint64).max / y));
        unchecked {
            uint64 prod = x * y;
            z = prod / d;
            if (prod % d != 0) z += 1;
        }
    }

    /// @dev Returns `ceil(x / d)`.
    function divUp(uint64 x, uint64 d) internal pure returns (uint64 z) {
        require(d != 0);
        unchecked {
            z = x / d;
            if (x % d != 0) z += 1;
        }
    }

    /// @dev Returns `max(0, x - y)`.
    function zeroFloorSub(uint64 x, uint64 y) internal pure returns (uint64 z) {
        unchecked {
            z = x > y ? x - y : 0;
        }
    }

    /// @dev Exponentiate `x` to `y` by squaring, denominated in base `b`.
    function rpow(uint64 x, uint64 y, uint64 b) internal pure returns (uint64 z) {
        unchecked {
            z = y == 0 ? b : 0;
            if (x != 0) {
                z = y % 2 == 0 ? b : x;
                uint64 half = b / 2;
                y = y / 2;
                while (y != 0) {
                    uint64 xx = x * x;
                    uint64 xxRound = xx + half;
                    require(xxRound >= xx && x <= type(uint64).max);
                    x = xxRound / b;
                    if (y % 2 != 0) {
                        uint64 zx = z * x;
                        uint64 zxRound = zx + half;
                        if (zx / x != z || zxRound < zx) {
                            require(x == 0);
                        }
                        z = zxRound / b;
                    }
                    y = y / 2;
                }
            }
        }
    }

    /// @dev Returns the square root of `x`.
    function sqrt(uint64 x) internal pure returns (uint64 z) {
        unchecked {
            if (x == 0) return 0;
            z = 181;
            uint64 r = 0;
            if (x >= 0x10000000000000000) { x >>= 64; r += 32; }
            if (x >= 0x100000000) { x >>= 32; r += 16; }
            if (x >= 0x10000) { x >>= 16; r += 8; }
            if (x >= 0x100) { x >>= 8; r += 4; }
            z <<= r / 2;
            z = (z * (x + 65536)) >> 18;
            z = (z + x / z) >> 1;
            z = (z + x / z) >> 1;
            z = (z + x / z) >> 1;
            z = (z + x / z) >> 1;
            z = (z + x / z) >> 1;
            z = (z + x / z) >> 1;
            z = (z + x / z) >> 1;
            if (z > x / z) z = x / z;
        }
    }

    /// @dev Returns the cube root of `x`.
    function cbrt(uint64 x) internal pure returns (uint64 z) {
        unchecked {
            if (x == 0) return 0;
            uint64 r = 0;
            uint64 temp = x;
            if (temp >= 0x10000000000000000) { temp >>= 64; r += 64; }
            if (temp >= 0x100000000) { temp >>= 32; r += 32; }
            if (temp >= 0x10000) { temp >>= 16; r += 16; }
            if (temp >= 0x100) { temp >>= 8; r += 8; }

            uint64 xorVal = 7 ^ (r % 3);
            z = (uint64(1) << (r / 3)) * (temp > 0xf ? 0xf : 1) / xorVal;
            if (z == 0) z = 1;

            z = (x / (z * z) + z + z) / 3;
            z = (x / (z * z) + z + z) / 3;
            z = (x / (z * z) + z + z) / 3;
            z = (x / (z * z) + z + z) / 3;
            z = (x / (z * z) + z + z) / 3;
            z = (x / (z * z) + z + z) / 3;
            z = (x / (z * z) + z + z) / 3;

            if (z > 0 && x / (z * z) < z) z -= 1;
        }
    }

    /// @dev Returns the square root of `x`, denominated in `WAD`.
    function sqrtWad(uint64 x) internal pure returns (uint64 z) {
        unchecked {
            uint64 tenPow4 = 10000;
            uint64 tenPow9 = 1000000000;
            z = tenPow4;
            if (x <= type(uint64).max / tenPow9 - 1) {
                x *= tenPow9;
                z = 1;
            }
            z *= sqrt(x);
        }
    }

    /// @dev Returns the cube root of `x`, denominated in `WAD`.
    function cbrtWad(uint64 x) internal pure returns (uint64 z) {
        unchecked {
            uint64 tenPow3 = 1000;
            uint64 tenPow6 = 1000000;
            uint64 tenPow9 = 1000000000;
            z = tenPow6;
            if (x <= (type(uint64).max / tenPow9) * tenPow9 - 1) {
                if (x >= type(uint64).max / tenPow9) {
                    x *= tenPow9;
                    z = tenPow3;
                } else {
                    x *= tenPow9;
                    z = 1;
                }
            }
            z *= cbrt(x);
        }
    }

    /// @dev Returns the factorial of `x`.
    function factorial(uint64 x) internal pure returns (uint64 result) {
        require(x < 21);
        unchecked {
            result = 1;
            for (; x > 0; x--) {
                result *= x;
            }
        }
    }

    /// @dev Returns the log2 of `x`.
    function log2(uint64 x) internal pure returns (uint64 r) {
        unchecked {
            r = 0;
            if (x >= 0x10000000000000000) { x >>= 64; r += 64; }
            if (x >= 0x100000000) { x >>= 32; r += 32; }
            if (x >= 0x10000) { x >>= 16; r += 16; }
            if (x >= 0x100) { x >>= 8; r += 8; }
            if (x >= 0x10) { x >>= 4; r += 4; }
            if (x >= 0x4) { x >>= 2; r += 2; }
            if (x >= 0x2) { r += 1; }
        }
    }

    /// @dev Returns the log2 of `x`, rounded up.
    function log2Up(uint64 x) internal pure returns (uint64 r) {
        r = log2(x);
        unchecked {
            if ((uint64(1) << r) < x) r += 1;
        }
    }

    /// @dev Returns the log10 of `x`.
    function log10(uint64 x) internal pure returns (uint64 r) {
        unchecked {
            r = 0;
            if (x >= 10000000000000000000) { x /= 10000000000000000000; r += 19; }
            if (x >= 10000000000) { x /= 10000000000; r += 10; }
            if (x >= 100000) { x /= 100000; r += 5; }
            if (x >= 10000) { x /= 10000; r += 4; }
            if (x >= 1000) { x /= 1000; r += 3; }
            if (x >= 100) { x /= 100; r += 2; }
            if (x >= 10) { r += 1; }
        }
    }

    /// @dev Returns the log10 of `x`, rounded up.
    function log10Up(uint64 x) internal pure returns (uint64 r) {
        r = log10(x);
        unchecked {
            uint64 p = 1;
            for (uint64 i = 0; i < r; i++) p *= 10;
            if (p < x) r += 1;
        }
    }

    /// @dev Returns the log256 of `x`.
    function log256(uint64 x) internal pure returns (uint64 r) {
        unchecked {
            r = 0;
            if (x >= 0x10000000000000000) { x >>= 64; r += 8; }
            if (x >= 0x100000000) { x >>= 32; r += 4; }
            if (x >= 0x10000) { x >>= 16; r += 2; }
            if (x >= 0x100) { r += 1; }
        }
    }

    /// @dev Returns the log256 of `x`, rounded up.
    function log256Up(uint64 x) internal pure returns (uint64 r) {
        r = log256(x);
        unchecked {
            if ((uint64(1) << (r * 8)) < x) r += 1;
        }
    }

    /// @dev Returns the scientific notation format `mantissa * 10 ** exponent` of `x`.
    function sci(uint64 x) internal pure returns (uint64 mantissa, uint64 exponent) {
        unchecked {
            mantissa = x;
            exponent = 0;
            if (mantissa > 0) {
                if (mantissa % 10000000000000000000 == 0) { mantissa /= 10000000000000000000; exponent += 19; }
                if (mantissa % 10000000000 == 0) { mantissa /= 10000000000; exponent += 10; }
                if (mantissa % 1000000 == 0) { mantissa /= 1000000; exponent += 6; }
                if (mantissa % 10000 == 0) { mantissa /= 10000; exponent += 4; }
                if (mantissa % 100 == 0) { mantissa /= 100; exponent += 2; }
                if (mantissa % 10 == 0) { mantissa /= 10; exponent += 1; }
            }
        }
    }

    /// @dev Convenience function for packing `x` into a smaller number using `sci`.
    function packSci(uint64 x) internal pure returns (uint64 packed) {
        uint64 mantissa;
        uint64 exponent;
        (mantissa, exponent) = sci(x);
        require(mantissa >> 57 == 0);
        packed = (mantissa << 7) | exponent;
    }

    /// @dev Convenience function for unpacking a packed number from `packSci`.
    function unpackSci(uint64 packed) internal pure returns (uint64 unpacked) {
        unchecked {
            uint64 mantissa = packed >> 7;
            uint64 exponent = packed & 0x7f;
            unpacked = mantissa;
            for (uint64 i = 0; i < exponent; i++) {
                unpacked *= 10;
            }
        }
    }

    /// @dev Returns the average of `x` and `y`.
    function avg(uint64 x, uint64 y) internal pure returns (uint64 z) {
        unchecked {
            z = (x & y) + ((x ^ y) >> 1);
        }
    }

    /// @dev Returns the average of `x` and `y`.
    function avg(int64 x, int64 y) internal pure returns (int64 z) {
        unchecked {
            z = (x >> 1) + (y >> 1) + (x & y & 1);
        }
    }

    /// @dev Returns the absolute value of `x`.
    function abs(int64 x) internal pure returns (uint64 z) {
        unchecked {
            if (x < 0) {
                z = uint64(-x);
            } else {
                z = uint64(x);
            }
        }
    }

    /// @dev Returns the absolute distance between `x` and `y`.
    function dist(int64 x, int64 y) internal pure returns (uint64 z) {
        unchecked {
            if (x > y) {
                z = uint64(x - y);
            } else {
                z = uint64(y - x);
            }
        }
    }

    /// @dev Returns the minimum of `x` and `y`.
    function min(uint64 x, uint64 y) internal pure returns (uint64 z) {
        z = x < y ? x : y;
    }

    /// @dev Returns the minimum of `x` and `y`.
    function min(int64 x, int64 y) internal pure returns (int64 z) {
        z = x < y ? x : y;
    }

    /// @dev Returns the maximum of `x` and `y`.
    function max(uint64 x, uint64 y) internal pure returns (uint64 z) {
        z = x > y ? x : y;
    }

    /// @dev Returns the maximum of `x` and `y`.
    function max(int64 x, int64 y) internal pure returns (int64 z) {
        z = x > y ? x : y;
    }

    /// @dev Returns `x`, bounded to `minValue` and `maxValue`.
    function clamp(uint64 x, uint64 minValue, uint64 maxValue) internal pure returns (uint64 z) {
        z = x < minValue ? minValue : (x > maxValue ? maxValue : x);
    }

    /// @dev Returns `x`, bounded to `minValue` and `maxValue`.
    function clamp(int64 x, int64 minValue, int64 maxValue) internal pure returns (int64 z) {
        z = x < minValue ? minValue : (x > maxValue ? maxValue : x);
    }

    /// @dev Returns greatest common divisor of `x` and `y`.
    function gcd(uint64 x, uint64 y) internal pure returns (uint64 z) {
        unchecked {
            z = x;
            while (y != 0) {
                uint64 t = y;
                y = z % y;
                z = t;
            }
        }
    }

    /// @dev Returns `x + y`, without checking for overflow.
    function rawAdd(uint64 x, uint64 y) internal pure returns (uint64 z) {
        unchecked { z = x + y; }
    }

    /// @dev Returns `x + y`, without checking for overflow.
    function rawAdd(int64 x, int64 y) internal pure returns (int64 z) {
        unchecked { z = x + y; }
    }

    /// @dev Returns `x - y`, without checking for underflow.
    function rawSub(uint64 x, uint64 y) internal pure returns (uint64 z) {
        unchecked { z = x - y; }
    }

    /// @dev Returns `x - y`, without checking for underflow.
    function rawSub(int64 x, int64 y) internal pure returns (int64 z) {
        unchecked { z = x - y; }
    }

    /// @dev Returns `x * y`, without checking for overflow.
    function rawMul(uint64 x, uint64 y) internal pure returns (uint64 z) {
        unchecked { z = x * y; }
    }

    /// @dev Returns `x * y`, without checking for overflow.
    function rawMul(int64 x, int64 y) internal pure returns (int64 z) {
        unchecked { z = x * y; }
    }

    /// @dev Returns `x / y`, returning 0 if `y` is zero.
    function rawDiv(uint64 x, uint64 y) internal pure returns (uint64 z) {
        unchecked { z = y == 0 ? 0 : x / y; }
    }

    /// @dev Returns `x / y`, returning 0 if `y` is zero.
    function rawSDiv(int64 x, int64 y) internal pure returns (int64 z) {
        unchecked { z = y == 0 ? 0 : x / y; }
    }

    /// @dev Returns `x % y`, returning 0 if `y` is zero.
    function rawMod(uint64 x, uint64 y) internal pure returns (uint64 z) {
        unchecked { z = y == 0 ? 0 : x % y; }
    }

    /// @dev Returns `x % y`, returning 0 if `y` is zero.
    function rawSMod(int64 x, int64 y) internal pure returns (int64 z) {
        unchecked { z = y == 0 ? 0 : x % y; }
    }

    /// @dev Returns `(x + y) % d`, return 0 if `d` if zero.
    function rawAddMod(uint64 x, uint64 y, uint64 d) internal pure returns (uint64 z) {
        unchecked { z = d == 0 ? 0 : (x + y) % d; }
    }

    /// @dev Returns `(x * y) % d`, return 0 if `d` if zero.
    function rawMulMod(uint64 x, uint64 y, uint64 d) internal pure returns (uint64 z) {
        unchecked { z = d == 0 ? 0 : (x * y) % d; }
    }

    /// @dev Helper for modular multiplication.
    function mulMod(uint64 x, uint64 y, uint64 d) private pure returns (uint64) {
        unchecked {
            if (d == 0) return 0;
            return (x * y) % d;
        }
    }
}