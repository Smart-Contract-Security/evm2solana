// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

/// @title Math library for liquidity
library LiquidityMath {
    /// @notice Add a signed liquidity delta to liquidity and revert if it overflows or underflows
    /// @param x The liquidity before change
    /// @param y The delta by which liquidity should be changed
    /// @return z The liquidity delta
    function addDelta(uint128 x, int128 y) internal pure returns (uint128 z) {
        // Solang does not support inline assembly, so we implement the logic in Solidity
        // The original assembly code does:
        // z = x + signextend(15, y)  (signextend 15 means sign-extend from 128 bits to 256 bits)
        // if z overflows 128 bits, revert with error code 0x93dafdf1
        
        // Sign-extend y from int128 to int256
        int256 yExtended = int256(y);
        
        // Add x (as uint256) to the sign-extended y
        // Since x is uint128 and yExtended is int256, we need to handle the addition carefully
        // The result should be a uint128, but we need to check for overflow/underflow
        
        // Convert x to int256 for the addition (x is always non-negative)
        int256 xInt = int256(uint256(x));
        
        // Perform the addition
        int256 result = xInt + yExtended;
        
        // Check if the result is within the valid uint128 range (0 to 2^128 - 1)
        if (result < 0 || result > int256(uint256(type(uint128).max))) {
            // Revert with the same error code as the original assembly
            // The original code uses mstore(0, 0x93dafdf1) and revert(0x1c, 0x04)
            // This is equivalent to revert with a custom error selector
            assembly {
                mstore(0, 0x93dafdf1)
                revert(0x1c, 0x04)
            }
        }
        
        // Cast the result back to uint128
        z = uint128(uint256(result));
    }
}