// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

/// @title Math library for liquidity
library LiquidityMath {
    /// @notice Add a signed liquidity delta to liquidity and revert if it overflows or underflows
    /// @param x The liquidity before change
    /// @param y The delta by which liquidity should be changed
    /// @return z The liquidity delta
    function addDelta(uint128 x, int128 y) internal pure returns (uint128 z) {
        // Convert y to uint128 and handle sign extension
        uint128 yAbs;
        if (y < 0) {
            yAbs = uint128(-y);
            if (x < yAbs) {
                revert("LiquidityMath: underflow");
            }
            z = x - yAbs;
        } else {
            yAbs = uint128(y);
            if (x > type(uint128).max - yAbs) {
                revert("LiquidityMath: overflow");
            }
            z = x + yAbs;
        }
    }
}