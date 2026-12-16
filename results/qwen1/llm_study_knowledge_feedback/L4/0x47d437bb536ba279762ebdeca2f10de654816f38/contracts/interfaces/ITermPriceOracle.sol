//SPDX-License-Identifier: CC-BY-NC-ND-4.0

interface ITermPriceOracle {
    struct Exp {
        uint64 mantissa;
    }

    /// @notice A function to return current market value given a token address and an amount
    /// @param token The address of the token to query
    /// @param amount The amount tokens to value
    /// @return The current market value of tokens at the specified amount, in USD
    @account(token)
    function usdValueOfTokens(
        address token,
        uint64 amount
    ) external view returns (Exp memory);
}