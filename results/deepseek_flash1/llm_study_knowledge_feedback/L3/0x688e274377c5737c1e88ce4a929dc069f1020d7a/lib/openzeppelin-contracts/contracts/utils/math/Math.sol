// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// @title Math
/// @notice OpenZeppelin Math 最小兼容库，本项目当前只需要全精度 mulDiv。
library Math {
    /// @notice 计算 floor(x * y / denominator)，支持 512 位中间乘积，避免 x * y 溢出。
    function mulDiv(uint256 x, uint256 y, uint256 denominator) internal pure returns (uint256 result) {
        unchecked {
            uint256 prod0;
            uint256 prod1;
            // Solang does not support inline assembly, so we implement the 512-bit multiplication manually
            // using 128-bit chunks to avoid overflow
            uint256 x_hi = x >> 128;
            uint256 x_lo = x & 0xFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFF;
            uint256 y_hi = y >> 128;
            uint256 y_lo = y & 0xFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFF;

            // Compute low 128x128 product
            uint256 lo_lo = x_lo * y_lo;
            uint256 lo_hi = x_lo * y_hi;
            uint256 hi_lo = x_hi * y_lo;
            uint256 hi_hi = x_hi * y_hi;

            // Combine into 256-bit product with carry
            uint256 mid = (lo_lo >> 128) + (lo_hi & 0xFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFF) + (hi_lo & 0xFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFF);
            prod0 = (lo_lo & 0xFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFF) | (mid << 128);
            prod1 = hi_hi + (lo_hi >> 128) + (hi_lo >> 128) + (mid >> 128);

            if (prod1 == 0) {
                require(denominator > 0, "Math: div0");
                return prod0 / denominator;
            }

            require(denominator > prod1, "Math: overflow");

            // Compute remainder using 512-bit modulo
            // Since we can't use mulmod for 512-bit, we use a simpler approach:
            // For the remainder, we compute (x * y) % denominator using the fact that
            // x * y = prod1 * 2^256 + prod0, and 2^256 mod denominator can be computed
            uint256 remainder;
            {
                // Compute 2^256 mod denominator using repeated squaring
                uint256 base = 2;
                uint256 exp = 256;
                uint256 pow2_256 = 1;
                while (exp > 0) {
                    if (exp & 1 == 1) {
                        pow2_256 = (pow2_256 * base) % denominator;
                    }
                    base = (base * base) % denominator;
                    exp >>= 1;
                }
                remainder = ((prod1 % denominator) * pow2_256 + prod0) % denominator;
            }

            // Compute twos complement of denominator
            uint256 twos = denominator & (0 - denominator);
            denominator = denominator / twos;
            prod0 = prod0 / twos;
            twos = (0 - twos) / twos + 1;
            prod0 |= prod1 * twos;

            // Newton-Raphson iteration for modular inverse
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