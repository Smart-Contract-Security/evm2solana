/// @title Math
/// @notice OpenZeppelin Math minimal compatible library, providing full precision mulDiv.
library Math {
    /// @notice Computes floor(x * y / denominator) with 128-bit intermediate product to avoid overflow.
    function mulDiv(uint64 x, uint64 y, uint64 denominator) internal pure returns (uint64 result) {
        require(denominator > 0);

        uint128 prod = uint128(x) * uint128(y);
        uint128 denom = uint128(denominator);

        require(prod / denom <= type(uint64).max);

        result = uint64(prod / denom);
        return result;
    }
}