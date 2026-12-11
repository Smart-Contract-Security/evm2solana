// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// @title Math
/// @notice OpenZeppelin Math minimal compatible library, only full-precision mulDiv is needed for this project.
library Math {
    /// @notice Computes floor(x * y / denominator) with 512-bit intermediate product to avoid x * y overflow.
    function mulDiv(uint256 x, uint256 y, uint256 denominator) internal pure returns (uint256 result) {
        unchecked {
            require(denominator > 0, "Math: div0");

            uint256 prod0 = x * y;
            uint256 prod1;

            if (x == 0 || y == 0) {
                return 0;
            }

            // Compute high 256 bits of the 512-bit product using base-2^64 arithmetic
            uint256 x0 = x & 0xFFFFFFFFFFFFFFFF;
            uint256 x1 = (x >> 64) & 0xFFFFFFFFFFFFFFFF;
            uint256 x2 = (x >> 128) & 0xFFFFFFFFFFFFFFFF;
            uint256 x3 = x >> 192;

            uint256 y0 = y & 0xFFFFFFFFFFFFFFFF;
            uint256 y1 = (y >> 64) & 0xFFFFFFFFFFFFFFFF;
            uint256 y2 = (y >> 128) & 0xFFFFFFFFFFFFFFFF;
            uint256 y3 = y >> 192;

            uint256 z0 = x0 * y0;
            uint256 z1 = x0 * y1 + x1 * y0;
            uint256 z2 = x0 * y2 + x1 * y1 + x2 * y0;
            uint256 z3 = x0 * y3 + x1 * y2 + x2 * y1 + x3 * y0;
            uint256 z4 = x1 * y3 + x2 * y2 + x3 * y1;
            uint256 z5 = x2 * y3 + x3 * y2;
            uint256 z6 = x3 * y3;

            uint256 c0 = z0 >> 64;
            uint256 s1 = z1 + c0;
            uint256 c1 = s1 >> 64;
            uint256 s2 = z2 + c1;
            uint256 c2 = s2 >> 64;
            uint256 s3 = z3 + c2;
            uint256 c3 = s3 >> 64;
            uint256 s4 = z4 + c3;
            uint256 c4 = s4 >> 64;
            uint256 s5 = z5 + c4;
            uint256 c5 = s5 >> 64;
            uint256 s6 = z6 + c5;

            prod1 = (s6 << 128) | ((s5 & 0xFFFFFFFFFFFFFFFF) << 64) | (s4 & 0xFFFFFFFFFFFFFFFF);

            if (prod1 == 0) {
                return prod0 / denominator;
            }

            require(denominator > prod1, "Math: overflow");

            // Compute remainder = (x * y) % denominator using modular multiplication
            uint256 remainder = 0;
            uint256 base = (1 << 128) % denominator;
            uint256 baseSq = (base * base) % denominator;

            uint256 xLo = x & 0xFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFF;
            uint256 xHi = x >> 128;
            uint256 yLo = y & 0xFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFF;
            uint256 yHi = y >> 128;

            uint256 t0 = (xLo * yLo) % denominator;
            uint256 t1 = ((xLo * yHi) % denominator * base) % denominator;
            uint256 t2 = ((xHi * yLo) % denominator * base) % denominator;
            uint256 t3 = ((xHi * yHi) % denominator * baseSq) % denominator;

            remainder = t0;
            remainder = (remainder + t1) % denominator;
            remainder = (remainder + t2) % denominator;
            remainder = (remainder + t3) % denominator;

            // Subtract remainder from the 512-bit product
            if (remainder > prod0) {
                prod1 -= 1;
            }
            prod0 -= remainder;

            // Factor out powers of 2 from denominator
            uint256 twos = denominator & (0 - denominator);
            denominator /= twos;
            prod0 /= twos;

            // Shift in the corresponding bits from prod1
            uint256 shift = 0;
            uint256 temp = twos;
            while (temp > 1) {
                temp >>= 1;
                shift++;
            }
            if (shift > 0) {
                prod0 |= prod1 << (256 - shift);
            }

            // Newton's method to find modular inverse of denominator mod 2^256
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
}