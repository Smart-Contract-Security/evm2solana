// SPDX-License-Identifier: MIT
pragma solidity ^0.8.4;

/// @notice Arithmetic library with operations for fixed-point numbers.
/// @author Solady (https://github.com/vectorized/solady/blob/main/src/utils/FixedPointMathLib.sol)
/// @author Modified from Solmate (https://github.com/transmissions11/solmate/blob/main/src/utils/FixedPointMathLib.sol)
library FixedPointMathLib {
    error ExpOverflow();
    error FactorialOverflow();
    error RPowOverflow();
    error MantissaOverflow();
    error MulWadFailed();
    error SMulWadFailed();
    error DivWadFailed();
    error SDivWadFailed();
    error MulDivFailed();
    error DivFailed();
    error FullMulDivFailed();
    error LnWadUndefined();
    error OutOfDomain();

    uint256 internal constant WAD = 1e18;

    function mulWad(uint256 x, uint256 y) internal pure returns (uint256 z) {
        unchecked {
            if (y != 0 && x > type(uint256).max / y) revert MulWadFailed();
            z = (x * y) / WAD;
        }
    }

    function sMulWad(int256 x, int256 y) internal pure returns (int256 z) {
        unchecked {
            z = x * y;
            if (!((x == 0 || z / x == y) && !(x == -1 && y == type(int256).min))) {
                revert SMulWadFailed();
            }
            z = z / int256(WAD);
        }
    }

    function rawMulWad(uint256 x, uint256 y) internal pure returns (uint256 z) {
        unchecked {
            z = (x * y) / WAD;
        }
    }

    function rawSMulWad(int256 x, int256 y) internal pure returns (int256 z) {
        unchecked {
            z = (x * y) / int256(WAD);
        }
    }

    function mulWadUp(uint256 x, uint256 y) internal pure returns (uint256 z) {
        unchecked {
            if (y != 0 && x > type(uint256).max / y) revert MulWadFailed();
            uint256 prod = x * y;
            z = prod / WAD;
            if (prod % WAD != 0) z += 1;
        }
    }

    function rawMulWadUp(uint256 x, uint256 y) internal pure returns (uint256 z) {
        unchecked {
            uint256 prod = x * y;
            z = prod / WAD;
            if (prod % WAD != 0) z += 1;
        }
    }

    function divWad(uint256 x, uint256 y) internal pure returns (uint256 z) {
        unchecked {
            if (y == 0 || (WAD != 0 && x > type(uint256).max / WAD)) revert DivWadFailed();
            z = (x * WAD) / y;
        }
    }

    function sDivWad(int256 x, int256 y) internal pure returns (int256 z) {
        unchecked {
            z = x * int256(WAD);
            if (!(y != 0 && z / int256(WAD) == x)) {
                revert SDivWadFailed();
            }
            z = z / y;
        }
    }

    function rawDivWad(uint256 x, uint256 y) internal pure returns (uint256 z) {
        unchecked {
            z = (x * WAD) / y;
        }
    }

    function rawSDivWad(int256 x, int256 y) internal pure returns (int256 z) {
        unchecked {
            z = (x * int256(WAD)) / y;
        }
    }

    function divWadUp(uint256 x, uint256 y) internal pure returns (uint256 z) {
        unchecked {
            if (y == 0 || (WAD != 0 && x > type(uint256).max / WAD)) revert DivWadFailed();
            uint256 prod = x * WAD;
            z = prod / y;
            if (prod % y != 0) z += 1;
        }
    }

    function rawDivWadUp(uint256 x, uint256 y) internal pure returns (uint256 z) {
        unchecked {
            uint256 prod = x * WAD;
            z = prod / y;
            if (prod % y != 0) z += 1;
        }
    }

    function powWad(int256 x, int256 y) internal pure returns (int256) {
        return expWad((lnWad(x) * y) / int256(WAD));
    }

    function expWad(int256 x) internal pure returns (int256 r) {
        unchecked {
            if (x <= -41446531673892822313) return r;
            if (!(x < 135305999368893231589)) revert ExpOverflow();

            x = (x << 78) / 5 ** 18;

            int256 k = ((x << 96) / 54916777467707473351141471128 + 2 ** 95) >> 96;
            x = x - k * 54916777467707473351141471128;

            int256 y = x + 1346386616545796478920950773328;
            y = ((y * x) >> 96) + 57155421227552351082224309758442;
            int256 p = y + x - 94201549194550492254356042504812;
            p = ((p * y) >> 96) + 28719021644029726153956944680412240;
            p = p * x + (4385272521454847904659076985693276 << 96);

            int256 q = x - 2855989394907223263936484059900;
            q = ((q * x) >> 96) + 50020603652535783019961831881945;
            q = ((q * x) >> 96) - 533845033583426703283633433725380;
            q = ((q * x) >> 96) + 3604857256930695427073651918091429;
            q = ((q * x) >> 96) - 14423608567350463180887372962807573;
            q = ((q * x) >> 96) + 26449188498355588339934803723976023;

            r = p / q;

            r = int256(
                (uint256(r) * 3822833074963236453042738258902158003155416615667) >> uint256(195 - k)
            );
        }
    }

    function lnWad(int256 x) internal pure returns (int256 r) {
        if (x <= 0) revert LnWadUndefined();
        unchecked {
            uint256 ux = uint256(x);
            uint256 log2x = 0;
            if (ux >= 0x100000000000000000000000000000000) { ux >>= 128; log2x += 128; }
            if (ux >= 0x10000000000000000) { ux >>= 64; log2x += 64; }
            if (ux >= 0x100000000) { ux >>= 32; log2x += 32; }
            if (ux >= 0x10000) { ux >>= 16; log2x += 16; }
            if (ux >= 0x100) { ux >>= 8; log2x += 8; }
            if (ux >= 0x10) { ux >>= 4; log2x += 4; }
            if (ux >= 0x4) { ux >>= 2; log2x += 2; }
            if (ux >= 0x2) { log2x += 1; }

            uint256 shiftAmount = 159 - log2x;
            uint256 xShifted = (uint256(x) << shiftAmount) >> 159;

            int256 p = int256(xShifted);
            p = ((((((((((((((p * 43456485725739037958740375743393) >> 96)
                + 24828157081833163892658089445524) * p) >> 96)
                + 3273285459638523848632254066296) * p) >> 96)
                - 11111509109440967052023855526967) * p) >> 96)
                - 45023709667254063763336534515857) * p) >> 96)
                - 14706773417378608786704636184526) * p)
                - (795164235651350426258249787498 << 96);

            int256 q = int256(xShifted) + 5573035233440673466300451813936;
            q = (int256(xShifted) * q >> 96) + 71694874799317883764090561454958;
            q = (int256(xShifted) * q >> 96) + 283447036172924575727196451306956;
            q = (int256(xShifted) * q >> 96) + 401686690394027663651624208769553;
            q = (int256(xShifted) * q >> 96) + 204048457590392012362485061816622;
            q = (int256(xShifted) * q >> 96) + 31853899698501571402653359427138;
            q = (int256(xShifted) * q >> 96) + 909429971244387300277376558375;

            int256 result = p / q;
            result = (result * 1677202110996718588342820967067443963516166) / int256(1);
            result += (16597577552685614221487285958193947469193820559219878177908093499208371 * int256(159 - shiftAmount));
            result += 600920179829731861736702779321621459595472258049074101567377883020018308;
            r = result >> 174;
        }
    }

    function lambertW0Wad(int256 x) internal pure returns (int256 w) {
        unchecked {
            if (x <= -367879441171442322) revert OutOfDomain();
            w = x;
            int256 wad = int256(WAD);
            int256 p = x;
            uint256 c = 0;
            uint256 i = 4;
            if (w <= 0x1ffffffffffff) {
                if (-0x4000000000000 <= w) {
                    i = 1;
                } else if (w <= -0x3ffffffffffffff) {
                    i = 32;
                }
            } else if (w >> 63 == 0) {
                uint256 uw = uint256(w);
                uint256 l = 0;
                if (uw >= 0x10000000000000000) { uw >>= 64; l += 64; }
                if (uw >= 0x100000000) { uw >>= 32; l += 32; }
                if (uw >= 0x10000) { uw >>= 16; l += 16; }
                if (uw >= 0x100) { uw >>= 8; l += 8; }
                if (uw >= 0x10) { uw >>= 4; l += 4; }
                if (uw >= 0x4) { uw >>= 2; l += 2; }
                if (uw >= 0x2) { l += 1; }
                w = int256((uint256(1) << l) * 7 / (l > 0 ? l : 1));
                c = l > 60 ? 1 : 0;
                i = 2 + (l > 53 ? 1 : 0) + c;
            } else {
                int256 ll = lnWad(w = lnWad(w));
                w = w - ll + (ll * 1023715080943847266) / w;
                i = 3 + (uint256(x) >> 68 == 0 ? 1 : 0);
                c = uint256(x) >> 143 == 0 ? 0 : 1;
                if (c == 0) {
                    do {
                        int256 e = expWad(w);
                        int256 t = (w * e) / wad;
                        w = w - ((t - x) * wad) / (e + t);
                        if (p <= w) break;
                        p = w;
                    } while (--i != 0);
                    if (w > 2) w -= 1;
                    return w;
                }
            }
            do {
                int256 e = expWad(w);
                int256 t = w + wad;
                int256 s = (w * e) - (x * wad);
                int256 denom = (e * t) - ((t + wad) * s) / (t + t);
                w = w - (s * wad) / denom;
                if (p <= w) break;
                p = w;
            } while (--i != c);
            if (w > 2) w -= 1;
            if (c != 0) {
                int256 t = w | 1;
                int256 xNew = (x * wad) / t;
                xNew = (t * (wad + lnWad(xNew)));
                w = xNew / (wad + t);
            }
        }
    }

    function fullMulDiv(uint256 x, uint256 y, uint256 d) internal pure returns (uint256 result) {
        if (d == 0) revert FullMulDivFailed();
        unchecked {
            uint256 mm = mulmod(x, y, type(uint256).max);
            uint256 p0 = x * y;
            uint256 p1 = mm - p0 - (mm < p0 ? 1 : 0);

            if (p1 == 0) {
                result = p0 / d;
                return result;
            }

            if (d <= p1) revert FullMulDivFailed();

            uint256 r = mulmod(x, y, d);
            uint256 t = d & (~d + 1);
            uint256 dOdd = d / t;
            uint256 inv = (3 * dOdd) ^ 2;
            inv *= 2 - dOdd * inv;
            inv *= 2 - dOdd * inv;
            inv *= 2 - dOdd * inv;
            inv *= 2 - dOdd * inv;
            inv *= 2 - dOdd * inv;
            inv *= 2 - dOdd * inv;

            uint256 p0Adj = p0 - r;
            uint256 p1Adj = p1 - (r > p0 ? 1 : 0);
            uint256 highPart = p1Adj * ((~t + 1) / t + 1);
            uint256 lowPart = p0Adj / t;
            result = (highPart + lowPart) * inv;
        }
    }

    function fullMulDivUp(uint256 x, uint256 y, uint256 d) internal pure returns (uint256 result) {
        result = fullMulDiv(x, y, d);
        unchecked {
            if (mulmod(x, y, d) != 0) {
                result += 1;
                if (result == 0) revert FullMulDivFailed();
            }
        }
    }

    function mulDiv(uint256 x, uint256 y, uint256 d) internal pure returns (uint256 z) {
        unchecked {
            if (d == 0 || (y != 0 && x > type(uint256).max / y)) revert MulDivFailed();
            z = (x * y) / d;
        }
    }

    function mulDivUp(uint256 x, uint256 y, uint256 d) internal pure returns (uint256 z) {
        unchecked {
            if (d == 0 || (y != 0 && x > type(uint256).max / y)) revert MulDivFailed();
            uint256 prod = x * y;
            z = prod / d;
            if (prod % d != 0) z += 1;
        }
    }

    function divUp(uint256 x, uint256 d) internal pure returns (uint256 z) {
        unchecked {
            if (d == 0) revert DivFailed();
            z = x / d;
            if (x % d != 0) z += 1;
        }
    }

    function zeroFloorSub(uint256 x, uint256 y) internal pure returns (uint256 z) {
        unchecked {
            z = x > y ? x - y : 0;
        }
    }

    function rpow(uint256 x, uint256 y, uint256 b) internal pure returns (uint256 z) {
        unchecked {
            z = y == 0 ? b : 0;
            if (x != 0) {
                z = (y & 1) != 0 ? x : b;
                uint256 half = b / 2;
                y >>= 1;
                while (y != 0) {
                    uint256 xx = x * x;
                    uint256 xxRound = xx + half;
                    if (xxRound < xx || x > type(uint128).max) revert RPowOverflow();
                    x = xxRound / b;
                    if ((y & 1) != 0) {
                        uint256 zx = z * x;
                        uint256 zxRound = zx + half;
                        if (zx / x != z || zxRound < zx) {
                            if (x != 0) revert RPowOverflow();
                        }
                        z = zxRound / b;
                    }
                    y >>= 1;
                }
            }
        }
    }

    function sqrt(uint256 x) internal pure returns (uint256 z) {
        unchecked {
            if (x == 0) return 0;
            z = 1;
            uint256 y = x;
            if (y >= 0x100000000000000000000000000000000) { y >>= 128; z <<= 64; }
            if (y >= 0x10000000000000000) { y >>= 64; z <<= 32; }
            if (y >= 0x100000000) { y >>= 32; z <<= 16; }
            if (y >= 0x10000) { y >>= 16; z <<= 8; }
            if (y >= 0x100) { y >>= 8; z <<= 4; }
            if (y >= 0x10) { y >>= 4; z <<= 2; }
            if (y >= 0x4) { z <<= 1; }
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

    function cbrt(uint256 x) internal pure returns (uint256 z) {
        unchecked {
            if (x == 0) return 0;
            uint256 xx = x;
            uint256 r = 0;
            if (xx >= 0x100000000000000000000000000000000) { xx >>= 128; r += 128; }
            if (xx >= 0x10000000000000000) { xx >>= 64; r += 64; }
            if (xx >= 0x100000000) { xx >>= 32; r += 32; }
            if (xx >= 0x10000) { xx >>= 16; r += 16; }
            if (xx >= 0x100) { xx >>= 8; r += 8; }

            z = (uint256(1) << (r / 3)) * (xx > 0xf ? 2 : 1);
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

    function sqrtWad(uint256 x) internal pure returns (uint256 z) {
        unchecked {
            z = 10 ** 9;
            if (x <= type(uint256).max / 10 ** 36 - 1) {
                x *= 10 ** 18;
                z = 1;
            }
            z *= sqrt(x);
        }
    }

    function cbrtWad(uint256 x) internal pure returns (uint256 z) {
        unchecked {
            z = 10 ** 12;
            if (x <= (type(uint256).max / 10 ** 36) * 10 ** 18 - 1) {
                if (x >= type(uint256).max / 10 ** 36) {
                    x *= 10 ** 18;
                    z = 10 ** 6;
                } else {
                    x *= 10 ** 36;
                    z = 1;
                }
            }
            z *= cbrt(x);
        }
    }

    function factorial(uint256 x) internal pure returns (uint256 result) {
        unchecked {
            if (x >= 58) revert FactorialOverflow();
            result = 1;
            for (; x > 0; x--) {
                result *= x;
            }
        }
    }

    function log2(uint256 x) internal pure returns (uint256 r) {
        unchecked {
            r = 0;
            if (x >= 0x100000000000000000000000000000000) { x >>= 128; r += 128; }
            if (x >= 0x10000000000000000) { x >>= 64; r += 64; }
            if (x >= 0x100000000) { x >>= 32; r += 32; }
            if (x >= 0x10000) { x >>= 16; r += 16; }
            if (x >= 0x100) { x >>= 8; r += 8; }
            if (x >= 0x10) { x >>= 4; r += 4; }
            if (x >= 0x4) { x >>= 2; r += 2; }
            if (x >= 0x2) { r += 1; }
        }
    }

    function log2Up(uint256 x) internal pure returns (uint256 r) {
        r = log2(x);
        unchecked {
            if ((uint256(1) << r) < x) r += 1;
        }
    }

    function log10(uint256 x) internal pure returns (uint256 r) {
        unchecked {
            r = 0;
            if (x >= 100000000000000000000000000000000000000) { x /= 100000000000000000000000000000000000000; r = 38; }
            if (x >= 100000000000000000000) { x /= 100000000000000000000; r += 20; }
            if (x >= 10000000000) { x /= 10000000000; r += 10; }
            if (x >= 100000) { x /= 100000; r += 5; }
            if (x >= 10000) { r += 4; x /= 10000; }
            if (x >= 1000) { r += 3; x /= 1000; }
            if (x >= 100) { r += 2; x /= 100; }
            if (x >= 10) { r += 1; }
        }
    }

    function log10Up(uint256 x) internal pure returns (uint256 r) {
        r = log10(x);
        unchecked {
            uint256 p = 1;
            for (uint256 i = 0; i < r; i++) p *= 10;
            if (p < x) r += 1;
        }
    }

    function log256(uint256 x) internal pure returns (uint256 r) {
        unchecked {
            r = 0;
            if (x >= 0x100000000000000000000000000000000) { x >>= 128; r += 16; }
            if (x >= 0x10000000000000000) { x >>= 64; r += 8; }
            if (x >= 0x100000000) { x >>= 32; r += 4; }
            if (x >= 0x10000) { x >>= 16; r += 2; }
            if (x >= 0x100) { r += 1; }
        }
    }

    function log256Up(uint256 x) internal pure returns (uint256 r) {
        r = log256(x);
        unchecked {
            if ((uint256(1) << (r * 8)) < x) r += 1;
        }
    }

    function sci(uint256 x) internal pure returns (uint256 mantissa, uint256 exponent) {
        unchecked {
            mantissa = x;
            exponent = 0;
            if (mantissa != 0) {
                if (mantissa % 1000000000000000000000000000000000 == 0) { mantissa /= 1000000000000000000000000000000000; exponent = 33; }
                if (mantissa % 10000000000000000000 == 0) { mantissa /= 10000000000000000000; exponent += 19; }
                if (mantissa % 1000000000000 == 0) { mantissa /= 1000000000000; exponent += 12; }
                if (mantissa % 1000000 == 0) { mantissa /= 1000000; exponent += 6; }
                if (mantissa % 10000 == 0) { mantissa /= 10000; exponent += 4; }
                if (mantissa % 100 == 0) { mantissa /= 100; exponent += 2; }
                if (mantissa % 10 == 0) { mantissa /= 10; exponent += 1; }
            }
        }
    }

    function packSci(uint256 x) internal pure returns (uint256 packed) {
        (uint256 mantissa, uint256 exponent) = sci(x);
        unchecked {
            if (mantissa >> 249 != 0) revert MantissaOverflow();
            packed = (mantissa << 7) | exponent;
        }
    }

    function unpackSci(uint256 packed) internal pure returns (uint256 unpacked) {
        unchecked {
            uint256 mantissa = packed >> 7;
            uint256 exponent = packed & 0x7f;
            uint256 power = 1;
            for (uint256 i = 0; i < exponent; i++) power *= 10;
            unpacked = mantissa * power;
        }
    }

    function avg(uint256 x, uint256 y) internal pure returns (uint256 z) {
        unchecked {
            z = (x & y) + ((x ^ y) >> 1);
        }
    }

    function avg(int256 x, int256 y) internal pure returns (int256 z) {
        unchecked {
            z = (x >> 1) + (y >> 1) + (x & y & 1);
        }
    }

    function abs(int256 x) internal pure returns (uint256 z) {
        unchecked {
            if (x < 0) {
                z = uint256(-x);
            } else {
                z = uint256(x);
            }
        }
    }

    function dist(int256 x, int256 y) internal pure returns (uint256 z) {
        unchecked {
            if (x > y) {
                z = uint256(x - y);
            } else {
                z = uint256(y - x);
            }
        }
    }

    function min(uint256 x, uint256 y) internal pure returns (uint256 z) {
        unchecked {
            z = x < y ? x : y;
        }
    }

    function min(int256 x, int256 y) internal pure returns (int256 z) {
        unchecked {
            z = x < y ? x : y;
        }
    }

    function max(uint256 x, uint256 y) internal pure returns (uint256 z) {
        unchecked {
            z = x > y ? x : y;
        }
    }

    function max(int256 x, int256 y) internal pure returns (int256 z) {
        unchecked {
            z = x > y ? x : y;
        }
    }

    function clamp(uint256 x, uint256 minValue, uint256 maxValue) internal pure returns (uint256 z) {
        unchecked {
            z = x < minValue ? minValue : (x > maxValue ? maxValue : x);
        }
    }

    function clamp(int256 x, int256 minValue, int256 maxValue) internal pure returns (int256 z) {
        unchecked {
            z = x < minValue ? minValue : (x > maxValue ? maxValue : x);
        }
    }

    function gcd(uint256 x, uint256 y) internal pure returns (uint256 z) {
        unchecked {
            z = x;
            while (y != 0) {
                uint256 t = y;
                y = z % y;
                z = t;
            }
        }
    }

    function rawAdd(uint256 x, uint256 y) internal pure returns (uint256 z) {
        unchecked {
            z = x + y;
        }
    }

    function rawAdd(int256 x, int256 y) internal pure returns (int256 z) {
        unchecked {
            z = x + y;
        }
    }

    function rawSub(uint256 x, uint256 y) internal pure returns (uint256 z) {
        unchecked {
            z = x - y;
        }
    }

    function rawSub(int256 x, int256 y) internal pure returns (int256 z) {
        unchecked {
            z = x - y;
        }
    }

    function rawMul(uint256 x, uint256 y) internal pure returns (uint256 z) {
        unchecked {
            z = x * y;
        }
    }

    function rawMul(int256 x, int256 y) internal pure returns (int256 z) {
        unchecked {
            z = x * y;
        }
    }

    function rawDiv(uint256 x, uint256 y) internal pure returns (uint256 z) {
        unchecked {
            z = y == 0 ? 0 : x / y;
        }
    }

    function rawSDiv(int256 x, int256 y) internal pure returns (int256 z) {
        unchecked {
            z = y == 0 ? 0 : x / y;
        }
    }

    function rawMod(uint256 x, uint256 y) internal pure returns (uint256 z) {
        unchecked {
            z = y == 0 ? 0 : x % y;
        }
    }

    function rawSMod(int256 x, int256 y) internal pure returns (int256 z) {
        unchecked {
            z = y == 0 ? 0 : x % y;
        }
    }

    function rawAddMod(uint256 x, uint256 y, uint256 d) internal pure returns (uint256 z) {
        unchecked {
            z = d == 0 ? 0 : addmod(x, y, d);
        }
    }

    function rawMulMod(uint256 x, uint256 y, uint256 d) internal pure returns (uint256 z) {
        unchecked {
            z = d == 0 ? 0 : mulmod(x, y, d);
        }
    }
}