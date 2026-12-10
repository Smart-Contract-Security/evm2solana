// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// @title Math
/// @notice OpenZeppelin Math minimal compatible library, this project currently only needs full precision mulDiv.
library Math {
    /// @notice Calculates floor(x * y / denominator), supports 512-bit intermediate product, avoids x * y overflow.
    function mulDiv(uint256 x, uint256 y, uint256 denominator) internal pure returns (uint256 result) {
        unchecked {
            require(denominator > 0, "Math: div0");

            uint256 prod0 = x * y;
            uint256 prod1;

            if (x == 0 || y == 0) {
                return 0;
            }

            // Compute the high 256 bits of the 512-bit product
            uint256 a = x >> 128;
            uint256 b = x & type(uint128).max;
            uint256 c = y >> 128;
            uint256 d = y & type(uint128).max;

            uint256 ac = a * c;
            uint256 bd = b * d;
            uint256 ad = a * d;
            uint256 bc = b * c;

            uint256 mid = ad + bc;
            uint256 carry = mid < ad ? 1 : 0;

            uint256 midLow = mid << 128;
            uint256 expectedProd0 = bd + midLow;
            uint256 carry2 = expectedProd0 < bd ? 1 : 0;

            prod1 = ac + (mid >> 128) + (carry << 128) + carry2;

            if (prod1 == 0) {
                return prod0 / denominator;
            }

            require(denominator > prod1, "Math: overflow");

            // Compute remainder using Solang-compatible modpow
            uint256 baseX = x % denominator;
            uint256 baseY = y % denominator;
            uint256 remainder = (baseX * baseY) % denominator;

            if (remainder > prod0) {
                prod1 -= 1;
            }
            prod0 -= remainder;

            // Factor powers of two out of denominator
            uint256 twos = denominator & (0 - denominator);
            denominator = denominator / twos;
            prod0 = prod0 / twos;

            // Shift down prod1 by log2(twos)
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