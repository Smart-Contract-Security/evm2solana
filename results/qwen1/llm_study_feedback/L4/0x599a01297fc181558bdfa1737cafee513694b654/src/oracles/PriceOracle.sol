// SPDX-License-Identifier: BSD-3-Clause
pragma solidity 0.8.19;

@program_id("Price0rac1e1111111111111111111111111111111")
abstract contract PriceOracle {
    /// @notice Indicator that this is a PriceOracle contract (for inspection)
    bool public constant isPriceOracle = true;

    /**
     * @notice Get the underlying price of a mToken asset
     * @param mToken The mToken to get the underlying price of
     * @return The underlying asset price mantissa (scaled by 1e18).
     *  Zero means the price is unavailable.
     */
    function getUnderlyingPrice(
        address mToken
    ) external view virtual returns (uint);
}