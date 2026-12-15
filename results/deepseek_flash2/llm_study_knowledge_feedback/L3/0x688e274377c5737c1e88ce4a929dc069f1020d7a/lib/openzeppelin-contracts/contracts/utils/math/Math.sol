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
            
            // Compute the product mod 2^256
            uint256 mm = mulmod(x, y, type(uint256).max);
            prod0 = x * y;
            prod1 = mm - prod0 - (mm < prod0 ? 1 : 0);

            if (prod1 == 0) {
                require(denominator > 0, "Math: div0");
                return prod0 / denominator;
            }

            require(denominator > prod1, "Math: overflow");

            uint256 remainder;
            remainder = mulmod(x, y, denominator);
            prod1 = prod1 - (remainder > prod0 ? 1 : 0);
            prod0 = prod0 - remainder;

            uint256 twos = denominator & (0 - denominator);
            denominator = denominator / twos;
            prod0 = prod0 / twos;
            twos = (0 - twos) / twos + 1;
            prod0 = prod0 | (prod1 * twos);

            uint256 inverse = (3 * denominator) ^ 2;
            inverse = inverse * (2 - denominator * inverse);
            inverse = inverse * (2 - denominator * inverse);
            inverse = inverse * (2 - denominator * inverse);
            inverse = inverse * (2 - denominator * inverse);
            inverse = inverse * (2 - denominator * inverse);
            inverse = inverse * (2 - denominator * inverse);

            result = prod0 * inverse;
            return result;
        }
    }
}