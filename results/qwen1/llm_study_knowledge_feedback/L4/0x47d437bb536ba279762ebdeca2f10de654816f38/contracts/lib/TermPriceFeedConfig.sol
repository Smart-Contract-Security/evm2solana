//SPDX-License-Identifier: CC-BY-NC-ND-4.0

/// @dev TermPriceFeedConfig represents the price feed contracts and the
struct TermPriceFeedConfig {
    /// @dev The price feed aggregator program id
    address priceFeed;
    /// @dev Price Feed oracle refresh rate before determined to be stale
    uint64 refreshRateThreshold;
}