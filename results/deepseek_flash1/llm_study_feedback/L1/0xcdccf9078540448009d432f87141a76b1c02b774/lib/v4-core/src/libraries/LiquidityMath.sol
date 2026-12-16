// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

/// @title Math library for liquidity
library LiquidityMath {
    /// @notice Add a signed liquidity delta to liquidity and revert if it overflows or underflows
    /// @param x The liquidity before change
    /// @param y The delta by which liquidity should be changed
    /// @return z The liquidity delta
    function addDelta(uint128 x, int128 y) internal pure returns (uint128 z) {
        // Convert to int256 to handle signed arithmetic safely
        int256 xInt = int256(uint256(x));
        int256 yInt = int256(y);
        int256 result = xInt + yInt;
        
        // Check for overflow/underflow
        require(result >= 0 && result <= type(uint128).max, "SafeCastOverflow");
        
        z = uint128(uint256(result));
    }
}