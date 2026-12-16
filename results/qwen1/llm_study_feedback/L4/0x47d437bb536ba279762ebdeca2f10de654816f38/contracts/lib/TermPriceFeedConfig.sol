//SPDX-License-Identifier: CC-BY-NC-ND-4.0
pragma solidity ^0.8.22;

/// @dev TermPriceFeedConfig represents the price feed contracts and the
struct TermPriceFeedConfig {
    /// @dev The price feed aggregator account address (replaces contract reference)
    address priceFeed;
    /// @dev Price Feed oracle refresh rate before determined to be stale
    uint256 refreshRateThreshold;
}