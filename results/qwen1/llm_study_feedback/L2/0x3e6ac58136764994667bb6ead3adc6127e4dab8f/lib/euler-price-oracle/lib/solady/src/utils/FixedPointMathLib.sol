// SPDX-License-Identifier: MIT
pragma solidity ^0.8.4;

/// @notice Arithmetic library with operations for fixed-point numbers.
/// @author Solady (https://github.com/vectorized/solady/blob/main/src/utils/FixedPointMathLib.sol)
/// @author Modified from Solmate (https://github.com/transmissions11/solmate/blob/main/src/utils/FixedPointMathLib.sol)
library FixedPointMathLib {
    uint256 internal constant WAD = 1e18;

    function mulWad(uint256 x, uint256 y) internal pure returns (uint256 z) {
        if (y != 0 && x > type(uint256).max / y) revert("MulWadFailed");
        z = (x * y) / WAD;
    }

    function sMulWad(int256 x, int256 y) internal pure returns (int256 z) {
        unchecked {
            z = x * y;
            if (!((x == 0 || z / x == y) && !(x == -1 && y == type(int256).min))) {
                revert("SMulWadFailed");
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
        if (y != 0 && x > type(uint256).max / y) revert("MulWadFailed");
        unchecked {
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
        if (y == 0 || (WAD != 0 && x > type(uint256).max / WAD)) revert("DivWadFailed");
        z = (x * WAD) / y;
    }

    function sDivWad(int256 x, int256 y) internal pure returns (int256 z) {
        unchecked {
            z = x * int256(WAD);
            if (!(y != 0 && z / int256(WAD) == x)) {
                revert("SDivWadFailed");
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
        if (y == 0 || (WAD != 0 && x > type(uint256).max / WAD)) revert("DivWadFailed");
        unchecked {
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
            if (!(x < 135305999368893231589)) revert("ExpOverflow");

            uint256 ux = uint256(x);
            ux = (ux << 78) / uint256(3814697265625);
            x = int256(ux);

            int256 k = ((x << 96) / 54916777467707473351141471128 + int256(uint256(1) << 95)) >> 96;
            x = x - k * 54916777467707473351141471128;

            int256 y = x + 1346386616545796478920950773328;
            y = ((y * x) >> 96) + 57155421227552351082224309758442;
            int256 p = y + x - 94201549194550492254356042504812;
            p = ((p * y) >> 96) + 28719021644029726153956944680412240;
            p = p * x + int256(uint256(4385272521454847904659076985693276) << 96);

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
        if (x <= 0) revert("LnWadUndefined");
        unchecked {
            uint256 ux = uint256(x);
            uint256 log2x = _log2Uint(ux);
            uint256 kVal = 255 - log2x;

            uint256 shiftedX = (ux << kVal) >> 159;

            int256 p = int256(shiftedX) - 11111509109440967052023855526967;
            p = (p * int256(shiftedX)) / int256(uint256(1) << 96) - 45023709667254063763336534515857;
            p = (p * int256(shiftedX)) / int256(uint256(1) << 96) - 14706773417378608786704636184526;
            p = p * int256(shiftedX) - int256(uint256(795164235651350426258249787498) << 96);

            int256 q = int256(shiftedX) + 5573035233440673466300451813936;
            q = (int256(shiftedX) * q) / int256(uint256(1) << 96) + 71694874799317883764090561454958;
            q = (int256(shiftedX) * q) / int256(uint256(1) << 96) + 283447036172924575727196451306956;
            q = (int256(shiftedX) * q) / int256(uint256(1) << 96) + 401686690394027663651624208769553;
            q = (int256(shiftedX) * q) / int256(uint256(1) << 96) + 204048457590392012362485061816622;
            q = (int256(shiftedX) * q) / int256(uint256(1) << 96) + 31853899698501571402653359427138;
            q = (int256(shiftedX) * q) / int256(uint256(1) << 96) + 909429971244387300277376558375;

            int256 pFinal = p / q;
            pFinal = pFinal * 1677202110996718588342820967067443963516166;
            pFinal = pFinal + 16597577552685614221487285958193947469193820559219878177908093499208371 * int256(159 - kVal);
            pFinal = pFinal + 600920179829731861736702779321621459595472258049074101567377883020018308;
            r = pFinal >> 174;
        }
    }

    function _log2Uint(uint256 x) private pure returns (uint256 r) {
        if (x >= 0x100000000000000000000000000000000) { x >>= 128; r += 128; }
        if (x >= 0x10000000000000000) { x >>= 64; r += 64; }
        if (x >= 0x100000000) { x >>= 32; r += 32; }
        if (x >= 0x10000) { x >>= 16; r += 16; }
        if (x >= 0x100) { x >>= 8; r += 8; }
        if (x >= 0x10) { x >>= 4; r += 4; }
        if (x >= 0x4) { x >>= 2; r += 2; }
        if (x >= 0x2) { r += 1; }
    }

    function lambertW0Wad(int256 x) internal pure returns (int256 w) {
        unchecked {
            if (x <= -367879441171442322) revert("OutOfDomain");
            w = x;
            int256 wad = int256(WAD);
            int256 p = x;
            uint256 c;
            uint256 i = 4;
            if (w <= 0x1ffffffffffff) {
                if (-0x4000000000000 <= w) {
                    i = 1;
                } else if (w <= -0x3ffffffffffffff) {
                    i = 32;
                }
            } else if (w >> 63 == 0) {
                uint256 l = _log2Uint(uint256(w));
                w = int256((l << 7) / (l > 31 ? 3 : (l == 0 ? 1 : l)));
                c = l > 60 ? 1 : 0;
                i = 2 + (l > 53 ? 1 : 0) + c;
            } else {
                w = lnWad(w);
                int256 ll = lnWad(w);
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
                w = w - (s * wad) / ((e * t) - ((t + wad) * s) / (t + t));
                if (p <= w) break;
                p = w;
            } while (--i != c);
            if (w > 2) w -= 1;
            if (c != 0) {
                int256 t = w | 1;
                x = (x * wad) / t;
                x = t * (wad + lnWad(x));
                w = x / (wad + t);
            }
        }
    }

    function fullMulDiv(uint256 x, uint256 y, uint256 d) internal pure returns (uint256 result) {
        if (d == 0) revert("FullMulDivFailed");
        unchecked {
            uint256 mm = mulmod(x, y, type(uint256).max);
            uint256 p0 = x * y;
            uint256 p1 = mm - p0 - (mm < p0 ? 1 : 0);
            if (p1 == 0) {
                result = p0 / d;
            } else {
                if (d <= p1) revert("FullMulDivFailed");
                uint256 r = mulmod(x, y, d);
                uint256 t = d & (~d + 1);
                uint256 dOdd = d / t;
                uint256 inv = (3 * dOdd) ^ 2;
                inv = inv * (2 - dOdd * inv);
                inv = inv * (2 - dOdd * inv);
                inv = inv * (2 - dOdd * inv);
                inv = inv * (2 - dOdd * inv);
                inv = inv * (2 - dOdd * inv);
                inv = inv * (2 - dOdd * inv);
                uint256 p0Adj = p0 - r;
                uint256 p1Adj = p1 - (r > p0 ? 1 : 0);
                uint256 high = p1Adj * ((~t + 1) / t + 1) + p0Adj / t;
                result = high * inv;
            }
        }
    }

    function fullMulDivUp(uint256 x, uint256 y, uint256 d) internal pure returns (uint256 result) {
        result = fullMulDiv(x, y, d);
        if (mulmod(x, y, d) != 0) {
            unchecked {
                result += 1;
                if (result == 0) revert("FullMulDivFailed");
            }
        }
    }

    function mulDiv(uint256 x, uint256 y, uint256 d) internal pure returns (uint256 z) {
        if (d == 0 || (y != 0 && x > type(uint256).max / y)) revert("MulDivFailed");
        unchecked {
            z = (x * y) / d;
        }
    }

    function mulDivUp(uint256 x, uint256 y, uint256 d) internal pure returns (uint256 z) {
        if (d == 0 || (y != 0 && x > type(uint256).max / y)) revert("MulDivFailed");
        unchecked {
            uint256 prod = x * y;
            z = prod / d;
            if (prod % d != 0) z += 1;
        }
    }

    function divUp(uint256 x, uint256 d) internal pure returns (uint256 z) {
        if (d == 0) revert("DivFailed");
        unchecked {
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
                z = y % 2 == 0 ? b : x;
                uint256 half = b / 2;
                y = y / 2;
                while (y != 0) {
                    uint256 xx = x * x;
                    uint256 xxRound = xx + half;
                    if (xxRound < xx || x >> 128 != 0) revert("RPowOverflow");
                    x = xxRound / b;
                    if (y % 2 != 0) {
                        uint256 zx = z * x;
                        uint256 zxRound = zx + half;
                        if ((x != 0 && zx / x != z) || zxRound < zx) revert("RPowOverflow");
                        z = zxRound / b;
                    }
                    y = y / 2;
                }
            }
        }
    }

    function sqrt(uint256 x) internal pure returns (uint256 z) {
        unchecked {
            if (x == 0) return 0;
            z = 1;
            uint256 r = 0;
            if (x >= uint256(1) << 128) { x >>= 128; r += 64; }
            if (x >= uint256(1) << 64) { x >>= 64; r += 32; }
            if (x >= uint256(1) << 32) { x >>= 32; r += 16; }
            if (x >= uint256(1) << 16) { x >>= 16; r += 8; }
            if (x >= uint256(1) << 8) { x >>= 8; r += 4; }
            if (x >= uint256(1) << 4) { x >>= 4; r += 2; }
            if (x >= uint256(1) << 2) { r += 1; }
            z = uint256(1) << (r / 2);
            z = (z + x / z) / 2;
            z = (z + x / z) / 2;
            z = (z + x / z) / 2;
            z = (z + x / z) / 2;
            z = (z + x / z) / 2;
            z = (z + x / z) / 2;
            z = (z + x / z) / 2;
            if (z > x / z) z = x / z;
        }
    }

    function cbrt(uint256 x) internal pure returns (uint256 z) {
        unchecked {
            if (x == 0) return 0;
            uint256 r = 0;
            uint256 temp = x;
            if (temp >= uint256(1) << 128) { temp >>= 128; r += 128; }
            if (temp >= uint256(1) << 64) { temp >>= 64; r += 64; }
            if (temp >= uint256(1) << 32) { temp >>= 32; r += 32; }
            if (temp >= uint256(1) << 16) { temp >>= 16; r += 16; }
            if (temp >= uint256(1) << 8) { temp >>= 8; r += 8; }
            if (temp >= uint256(1) << 4) { temp >>= 4; r += 4; }
            if (temp >= uint256(1) << 2) { temp >>= 2; r += 2; }
            if (temp >= uint256(1) << 1) { r += 1; }

            z = uint256(1) << (r / 3);
            if (z == 0) z = 1;
            z = (x / (z * z) + z + z) / 3;
            z = (x / (z * z) + z + z) / 3;
            z = (x / (z * z) + z + z) / 3;
            z = (x / (z * z) + z + z) / 3;
            z = (x / (z * z) + z + z) / 3;
            z = (x / (z * z) + z + z) / 3;
            z = (x / (z * z) + z + z) / 3;
            if (z * z * z > x) {
                z -= 1;
            }
        }
    }

    function sqrtWad(uint256 x) internal pure returns (uint256 z) {
        unchecked {
            z = 1000000000;
            if (x <= type(uint256).max / 1000000000000000000000000000000000000 - 1) {
                x *= 1000000000000000000;
                z = 1;
            }
            z *= sqrt(x);
        }
    }

    function cbrtWad(uint256 x) internal pure returns (uint256 z) {
        unchecked {
            z = 1000000000000;
            if (x <= (type(uint256).max / 1000000000000000000000000000000000000) * 1000000000000000000 - 1) {
                if (x >= type(uint256).max / 1000000000000000000000000000000000000) {
                    x *= 1000000000000000000;
                    z = 1000000;
                } else {
                    x *= 1000000000000000000000000000000000000;
                    z = 1;
                }
            }
            z *= cbrt(x);
        }
    }

    function factorial(uint256 x) internal pure returns (uint256 result) {
        if (x >= 58) revert("FactorialOverflow");
        unchecked {
            result = 1;
            for (; x > 0; x--) {
                result *= x;
            }
        }
    }

    function log2(uint256 x) internal pure returns (uint256 r) {
        r = _log2Uint(x);
    }

    function log2Up(uint256 x) internal pure returns (uint256 r) {
        r = log2(x);
        unchecked {
            if ((uint256(1) << r) < x) r += 1;
        }
    }

    function log10(uint256 x) internal pure returns (uint256 r) {
        unchecked {
            if (x >= 100000000000000000000000000000000000000) {
                x /= 100000000000000000000000000000000000000;
                r = 38;
            }
            if (x >= 100000000000000000000) {
                x /= 100000000000000000000;
                r += 20;
            }
            if (x >= 10000000000) {
                x /= 10000000000;
                r += 10;
            }
            if (x >= 100000) {
                x /= 100000;
                r += 5;
            }
            if (x >= 10000) r += 1;
            if (x >= 1000) r += 1;
            if (x >= 100) r += 1;
            if (x >= 10) r += 1;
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
        r = _log2Uint(x) / 8;
    }

    function log256Up(uint256 x) internal pure returns (uint256 r) {
        r = log256(x);
        unchecked {
            uint256 p = uint256(1) << (r * 8);
            if (p < x) r += 1;
        }
    }

    function sci(uint256 x) internal pure returns (uint256 mantissa, uint256 exponent) {
        unchecked {
            mantissa = x;
            if (mantissa != 0) {
                if (mantissa % 1000000000000000000000000000000000 == 0) {
                    mantissa /= 1000000000000000000000000000000000;
                    exponent = 33;
                }
                if (mantissa % 10000000000000000000 == 0) {
                    mantissa /= 10000000000000000000;
                    exponent += 19;
                }
                if (mantissa % 1000000000000 == 0) {
                    mantissa /= 1000000000000;
                    exponent += 12;
                }
                if (mantissa % 1000000 == 0) {
                    mantissa /= 1000000;
                    exponent += 6;
                }
                if (mantissa % 10000 == 0) {
                    mantissa /= 10000;
                    exponent += 4;
                }
                if (mantissa % 100 == 0) {
                    mantissa /= 100;
                    exponent += 2;
                }
                if (mantissa % 10 == 0) {
                    mantissa /= 10;
                    exponent += 1;
                }
            }
        }
    }

    function packSci(uint256 x) internal pure returns (uint256 packed) {
        uint256 exponent;
        (x, exponent) = sci(x);
        if (x >> 249 != 0) revert("MantissaOverflow");
        packed = (x << 7) | exponent;
    }

    function unpackSci(uint256 packed) internal pure returns (uint256 unpacked) {
        unchecked {
            uint256 mantissa = packed >> 7;
            uint256 exponent = packed & 0x7f;
            uint256 p = 1;
            for (uint256 i = 0; i < exponent; i++) p *= 10;
            unpacked = mantissa * p;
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
        z = x < y ? x : y;
    }

    function min(int256 x, int256 y) internal pure returns (int256 z) {
        z = x < y ? x : y;
    }

    function max(uint256 x, uint256 y) internal pure returns (uint256 z) {
        z = x > y ? x : y;
    }

    function max(int256 x, int256 y) internal pure returns (int256 z) {
        z = x > y ? x : y;
    }

    function clamp(uint256 x, uint256 minValue, uint256 maxValue) internal pure returns (uint256 z) {
        z = x < minValue ? minValue : (x > maxValue ? maxValue : x);
    }

    function clamp(int256 x, int256 minValue, int256 maxValue) internal pure returns (int256 z) {
        z = x < minValue ? minValue : (x > maxValue ? maxValue : x);
    }

    function gcd(uint256 x, uint256 y) internal pure returns (uint256 z) {
        unchecked {
            while (y != 0) {
                uint256 t = y;
                y = x % y;
                x = t;
            }
            z = x;
        }
    }

    function rawAdd(uint256 x, uint256 y) internal pure returns (uint256 z) {
        unchecked { z = x + y; }
    }

    function rawAdd(int256 x, int256 y) internal pure returns (int256 z) {
        unchecked { z = x + y; }
    }

    function rawSub(uint256 x, uint256 y) internal pure returns (uint256 z) {
        unchecked { z = x - y; }
    }

    function rawSub(int256 x, int256 y) internal pure returns (int256 z) {
        unchecked { z = x - y; }
    }

    function rawMul(uint256 x, uint256 y) internal pure returns (uint256 z) {
        unchecked { z = x * y; }
    }

    function rawMul(int256 x, int256 y) internal pure returns (int256 z) {
        unchecked { z = x * y; }
    }

    function rawDiv(uint256 x, uint256 y) internal pure returns (uint256 z) {
        unchecked { z = y == 0 ? 0 : x / y; }
    }

    function rawSDiv(int256 x, int256 y) internal pure returns (int256 z) {
        unchecked { z = y == 0 ? 0 : x / y; }
    }

    function rawMod(uint256 x, uint256 y) internal pure returns (uint256 z) {
        unchecked { z = y == 0 ? 0 : x % y; }
    }

    function rawSMod(int256 x, int256 y) internal pure returns (int256 z) {
        unchecked { z = y == 0 ? 0 : x % y; }
    }

    function rawAddMod(uint256 x, uint256 y, uint256 d) internal pure returns (uint256 z) {
        unchecked { z = d == 0 ? 0 : (x + y) % d; }
    }

    function rawMulMod(uint256 x, uint256 y, uint256 d) internal pure returns (uint256 z) {
        z = mulmod(x, y, d);
    }
}