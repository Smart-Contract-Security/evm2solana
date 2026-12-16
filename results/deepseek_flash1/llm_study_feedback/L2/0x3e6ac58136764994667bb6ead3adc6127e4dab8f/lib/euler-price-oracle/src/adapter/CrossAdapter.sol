// SPDX-License-Identifier: GPL-2.0-or-later
pragma solidity ^0.8.0;

/// @title CrossAdapter
/// @custom:security-contact security@euler.xyz
/// @author Euler Labs (https://www.eulerlabs.com/)
/// @notice PriceOracle that chains two PriceOracles.
/// @dev For example, CrossAdapter can price wstETH/USD by querying a wstETH/stETH oracle and a stETH/USD oracle.
contract CrossAdapter {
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
    function getQuote(uint256 inAmount, address _base, address _quote) public view returns (uint256) {
        bool inverse = getDirectionOrRevert(_base, base, _quote, quote);

        if (inverse) {
            inAmount = callGetQuote(oracleCrossQuote, inAmount, quote, cross);
            return callGetQuote(oracleBaseCross, inAmount, cross, base);
        } else {
            inAmount = callGetQuote(oracleBaseCross, inAmount, base, cross);
            return callGetQuote(oracleCrossQuote, inAmount, cross, quote);
        }
    }

    /// @notice Determines the direction of the quote and reverts if the pair is not supported.
    /// @param _base The token that is being priced.
    /// @param _baseExpected The expected base token.
    /// @param _quote The token that is the unit of account.
    /// @param _quoteExpected The expected quote token.
    /// @return True if the direction is inverse (quote/base), false if forward (base/quote).
    function getDirectionOrRevert(address _base, address _baseExpected, address _quote, address _quoteExpected) internal pure returns (bool) {
        if (_base == _baseExpected && _quote == _quoteExpected) {
            return false;
        }
        if (_base == _quoteExpected && _quote == _baseExpected) {
            return true;
        }
        revert("Unsupported pair");
    }

    /// @notice Calls the getQuote function on an external oracle contract.
    /// @param oracle The address of the oracle contract.
    /// @param amount The amount to convert.
    /// @param from The token being priced.
    /// @param to The token that is the unit of account.
    /// @return The converted amount.
    function callGetQuote(address oracle, uint256 amount, address from, address to) internal view returns (uint256) {
        (bool success, bytes memory data) = oracle.staticcall(
            abi.encodeWithSignature("getQuote(uint256,address,address)", amount, from, to)
        );
        require(success, "Oracle call failed");
        return abi.decode(data, (uint256));
    }
}