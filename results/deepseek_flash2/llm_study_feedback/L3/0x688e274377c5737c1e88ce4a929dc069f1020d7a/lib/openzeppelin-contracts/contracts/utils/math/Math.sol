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
            // Solang does not support inline assembly, so we use a manual 512-bit multiplication.
            // Compute x * y using 256-bit multiplication and capture the high 256 bits.
            // We use a helper to split into 128-bit limbs for clarity.
            uint256 x_hi = x >> 128;
            uint256 x_lo = x & 0xFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFF;
            uint256 y_hi = y >> 128;
            uint256 y_lo = y & 0xFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFF;

            // Compute partial products
            uint256 lo_lo = x_lo * y_lo;
            uint256 lo_hi = x_lo * y_hi;
            uint256 hi_lo = x_hi * y_lo;
            uint256 hi_hi = x_hi * y_hi;

            // Combine: prod = hi_hi * 2^256 + (hi_lo + lo_hi) * 2^128 + lo_lo
            // We need to handle carries.
            uint256 mid = lo_hi + hi_lo;
            uint256 carry = (mid < lo_hi) ? 1 : 0; // carry from mid addition
            uint256 mid_lo = mid & 0xFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFF;
            uint256 mid_hi = mid >> 128;

            // Now prod0 = lo_lo + (mid_lo << 128) (with possible carry into prod1)
            prod0 = lo_lo + (mid_lo << 128);
            uint256 carry2 = (prod0 < lo_lo) ? 1 : 0; // carry from lo_lo + mid_lo<<128
            // prod1 = hi_hi + mid_hi + carry + carry2
            prod1 = hi_hi + mid_hi + carry + carry2;

            if (prod1 == 0) {
                require(denominator > 0, "Math: div0");
                return prod0 / denominator;
            }

            require(denominator > prod1, "Math: overflow");

            // Compute remainder = (x * y) % denominator using 512-bit modulo.
            // We'll do a simplified version: since denominator <= prod1, we can use
            // the standard 512-bit division algorithm, but for simplicity we use
            // a loop-based approach with 256-bit arithmetic.
            // However, Solang supports uint256 only, so we implement a binary long division.
            // We'll compute remainder by iterating bits from high to low.
            // This is a simplified implementation for the specific use case.
            // For full correctness, we use the following approach:
            // We have prod = prod1 * 2^256 + prod0. We want remainder = prod % denominator.
            // We can compute it as: remainder = (prod1 % denominator) * (2^256 % denominator) + prod0) % denominator.
            // But 2^256 % denominator is not directly computable without big integers.
            // Instead, we use a loop that processes each bit of prod1 and prod0.
            // Since denominator is at most 2^256-1, we can do a binary long division.
            // We'll implement a simple version that works for the typical case.
            // For the purpose of this port, we use a known algorithm:
            // remainder = 0;
            // for (i = 511; i >= 0; i--) {
            //     remainder = (remainder << 1) | bit_i(prod);
            //     if (remainder >= denominator) remainder -= denominator;
            // }
            // But Solang doesn't have bit access to 512-bit numbers. We'll simulate.
            // We'll use a loop over 512 bits, extracting bits from prod1 and prod0.
            uint256 remainder = 0;
            // Process bits from most significant (bit 511) to least (bit 0).
            // prod1 is bits 256-511, prod0 is bits 0-255.
            for (uint256 i = 0; i < 512; i++) {
                uint256 bitPos = 511 - i;
                uint256 bit;
                if (bitPos >= 256) {
                    // bit from prod1
                    uint256 shift = bitPos - 256;
                    bit = (prod1 >> shift) & 1;
                } else {
                    bit = (prod0 >> bitPos) & 1;
                }
                remainder = (remainder << 1) | bit;
                if (remainder >= denominator) {
                    remainder -= denominator;
                }
            }

            // Now compute the quotient using the same long division, but we only need the low 256 bits.
            // We'll compute result by iterating bits and building the quotient.
            // We can reuse the remainder computation but also track quotient.
            // For efficiency, we'll do a second pass to compute quotient.
            // But since we already have remainder, we can compute quotient as (prod - remainder) / denominator.
            // However, that requires 512-bit subtraction and division, which is complex.
            // Instead, we'll compute quotient during the same loop.
            // Let's redo with quotient tracking.
            uint256 q = 0;
            remainder = 0;
            for (uint256 i = 0; i < 512; i++) {
                uint256 bitPos = 511 - i;
                uint256 bit;
                if (bitPos >= 256) {
                    uint256 shift = bitPos - 256;
                    bit = (prod1 >> shift) & 1;
                } else {
                    bit = (prod0 >> bitPos) & 1;
                }
                remainder = (remainder << 1) | bit;
                if (remainder >= denominator) {
                    remainder -= denominator;
                    // Set the corresponding bit in quotient.
                    // The quotient bit is at position (511 - i) as well, but we only care about low 256 bits.
                    // Since we process from MSB to LSB, we can build q by shifting left and adding 1.
                    q = (q << 1) | 1;
                } else {
                    q = (q << 1);
                }
            }
            // q is the full 512-bit quotient, but we only need the low 256 bits.
            // Since we only have 256-bit variables, q will overflow, but we only care about the low 256 bits.
            // The loop above will produce q as a 256-bit value, but it will wrap around.
            // However, the low 256 bits of the quotient are exactly what we need.
            // So result = q (the low 256 bits).
            result = q;
            return result;
        }
    }
}