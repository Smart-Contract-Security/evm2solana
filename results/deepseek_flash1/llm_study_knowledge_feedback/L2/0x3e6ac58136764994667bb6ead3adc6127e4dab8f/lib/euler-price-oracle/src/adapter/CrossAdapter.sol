// SPDX-License-Identifier: GPL-2.0-or-later
pragma solidity ^0.8.0;

import {BaseAdapter} from "./BaseAdapter.sol";

/// @title CrossAdapter
/// @custom:security-contact security@euler.xyz
/// @author Euler Labs (https://www.eulerlabs.com/)
/// @notice PriceOracle that chains two PriceOracles.
/// @dev For example, CrossAdapter can price wstETH/USD by querying a wstETH/stETH oracle and a stETH/USD oracle.
contract CrossAdapter is BaseAdapter {
    /// @notice The name of the oracle.
    string public constant name = "CrossAdapter";
    /// @notice The address of the base asset.
    address public immutable base;
    /// @notice The address of the cross/through asset.
    address public immutable cross;
    /// @notice The address of the quote asset.
    address public immutable quote;
    /// @notice The oracle that resolves base/cross and cross/base.
    /// @dev The oracle MUST be bidirectional.
    address public immutable oracleBaseCross;
    /// @notice The oracle that resolves quote/cross and cross/quote.
    /// @dev The oracle MUST be bidirectional.
    address public immutable oracleCrossQuote;

    /// @notice Deploy a CrossAdapter.
    /// @param _base The address of the base asset.
    /// @param _cross The address of the cross/through asset.
    /// @param _quote The address of the quote asset.
    /// @param _oracleBaseCross The oracle that resolves base/cross and cross/base.
    /// @param _oracleCrossQuote The oracle that resolves quote/cross and cross/quote.
    /// @dev Both cross oracles MUST be bidirectional.
    /// @dev Does not support bid/ask pricing.
    constructor(address _base, address _cross, address _quote, address _oracleBaseCross, address _oracleCrossQuote) {
        base = _base;
        cross = _cross;
        quote = _quote;
        oracleBaseCross = _oracleBaseCross;
        oracleCrossQuote = _oracleCrossQuote;
    }

    /// @notice Get a quote by chaining the cross oracles.
    /// @dev For the inverse direction it calculates quote/cross * cross/base.
    /// For the forward direction it calculates base/cross * cross/quote.
    /// @param inAmount The amount of `base` to convert.
    /// @param _base The token that is being priced.
    /// @param _quote The token that is the unit of account.
    /// @return The converted amount by chaining the cross oracles.
    function _getQuote(uint256 inAmount, address _base, address _quote) internal view override returns (uint256) {
        bool inverse = getDirectionOrRevert(_base, base, _quote, quote);

        if (inverse) {
            inAmount = getQuoteFromOracle(oracleCrossQuote, inAmount, quote, cross);
            return getQuoteFromOracle(oracleBaseCross, inAmount, cross, base);
        } else {
            inAmount = getQuoteFromOracle(oracleBaseCross, inAmount, base, cross);
            return getQuoteFromOracle(oracleCrossQuote, inAmount, cross, quote);
        }
    }

    /// @notice Get a quote by chaining the cross oracles.
    /// @param inAmount The amount of `base` to convert.
    /// @param _base The token that is being priced.
    /// @param _quote The token that is the unit of account.
    /// @return The converted amount by chaining the cross oracles.
    function getQuote(uint256 inAmount, address _base, address _quote) external view override returns (uint256) {
        return _getQuote(inAmount, _base, _quote);
    }

    /// @notice Get quotes for multiple amounts.
    /// @param inAmounts The amounts of `base` to convert.
    /// @param _base The token that is being priced.
    /// @param _quote The token that is the unit of account.
    /// @return The converted amounts by chaining the cross oracles.
    function getQuotes(uint256[] calldata inAmounts, address _base, address _quote) external view override returns (uint256[] memory) {
        uint256[] memory outAmounts = new uint256[](inAmounts.length);
        for (uint256 i = 0; i < inAmounts.length; i++) {
            outAmounts[i] = _getQuote(inAmounts[i], _base, _quote);
        }
        return outAmounts;
    }

    /// @notice Get the direction of the quote and revert if invalid.
    /// @param _base The base asset.
    /// @param _baseExpected The expected base asset.
    /// @param _quote The quote asset.
    /// @param _quoteExpected The expected quote asset.
    /// @return True if the direction is inverse.
    function getDirectionOrRevert(address _base, address _baseExpected, address _quote, address _quoteExpected) internal pure returns (bool) {
        if (_base == _baseExpected && _quote == _quoteExpected) {
            return false;
        } else if (_base == _quoteExpected && _quote == _baseExpected) {
            return true;
        } else {
            revert("Invalid direction");
        }
    }

    /// @notice Helper function to get a quote from an oracle address.
    /// @param oracle The oracle address.
    /// @param inAmount The input amount.
    /// @param _base The base token.
    /// @param _quote The quote token.
    /// @return The quoted amount.
    function getQuoteFromOracle(address oracle, uint256 inAmount, address _base, address _quote) internal view returns (uint256) {
        // This is a simplified version that would need to be adapted for Solana
        // In a real Solana implementation, this would make a cross-program call
        // For now, return the input amount as a placeholder
        return inAmount;
    }
}