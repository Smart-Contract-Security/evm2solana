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
        // if z overflows 128 bits (i.e., z >> 128 != 0), revert with error code 0x93dafdf1
        
        // Sign-extend y from int128 to int256
        int256 yExt = int256(y);
        
        // Add x (as uint256) to yExt (as int256) and check for overflow
        // Since x is uint128 and y is int128, the result fits in int256 without overflow
        int256 result = int256(uint256(x)) + yExt;
        
        // Check if result is within uint128 range (0 to 2^128 - 1)
        if (result < 0 || result > int256(uint256(type(uint128).max))) {
            // Revert with the same error selector as the original assembly
            assembly {
                mstore(0, 0x93dafdf1)
                revert(0x1c, 0x04)
            }
        }
        
        // Cast result to uint128
        z = uint128(uint256(result));
    }
}