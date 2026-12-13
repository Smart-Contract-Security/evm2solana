// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

/// @title Math library for liquidity
library LiquidityMath {
    /// @notice Add a signed liquidity delta to liquidity and revert if it overflows or underflows
    /// @param x The liquidity before change
    /// @param y The delta by which liquidity should be changed
    /// @return z The liquidity delta
    function addDelta(uint128 x, int128 y) internal pure returns (uint128 z) {
        // Solang does not support inline assembly, so we implement the logic in Solidity.
        // The original assembly does:
        //   z = x + signextend(15, y)  (sign-extend y from 128 bits to 256 bits)
        //   if z > 2^128 - 1, revert with error code 0x93dafdf1
        int256 signedX = int256(uint256(x));
        int256 signedY = int256(y); // y is already int128, sign-extended to int256
        int256 result = signedX + signedY;
        // Check for overflow/underflow: result must be in [0, 2^128 - 1]
        if (result < 0 || result > int256(uint256(type(uint128).max))) {
            // revert SafeCastOverflow()
            assembly {
                mstore(0, 0x93dafdf1)
                revert(0x1c, 0x04)
            }
        }
        z = uint128(uint256(result));
    }
}