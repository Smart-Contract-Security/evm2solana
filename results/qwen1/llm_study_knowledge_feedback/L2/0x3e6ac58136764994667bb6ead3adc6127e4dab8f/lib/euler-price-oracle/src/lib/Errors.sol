// SPDX-License-Identifier: GPL-2.0-or-later

/// @title Errors
/// @custom:security-contact security@euler.xyz
/// @author Euler Labs (https://www.eulerlabs.com/)
/// @notice Collects common errors in PriceOracles.
library Errors {
    /// @notice The external feed returned an invalid answer.
    function PriceOracle_InvalidAnswer() internal pure {
        revert("PriceOracle_InvalidAnswer");
    }
    /// @notice The configuration parameters for the PriceOracle are invalid.
    function PriceOracle_InvalidConfiguration() internal pure {
        revert("PriceOracle_InvalidConfiguration");
    }
    /// @notice The base/quote path is not supported.
    /// @param base The address of the base asset.
    /// @param quote The address of the quote asset.
    function PriceOracle_NotSupported(address base, address quote) internal pure {
        revert("PriceOracle_NotSupported");
    }
    /// @notice The quote cannot be completed due to overflow.
    function PriceOracle_Overflow() internal pure {
        revert("PriceOracle_Overflow");
    }
    /// @notice The price is too stale.
    /// @param staleness The time elapsed since the price was updated.
    /// @param maxStaleness The maximum time elapsed since the last price update.
    function PriceOracle_TooStale(uint64 staleness, uint64 maxStaleness) internal pure {
        revert("PriceOracle_TooStale");
    }
    /// @notice The method can only be called by the governor.
    function Governance_CallerNotGovernor() internal pure {
        revert("Governance_CallerNotGovernor");
    }
}