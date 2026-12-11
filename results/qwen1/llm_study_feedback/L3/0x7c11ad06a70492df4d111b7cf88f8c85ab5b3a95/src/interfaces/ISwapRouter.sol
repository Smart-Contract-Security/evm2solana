// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

/// @notice Thin forwarder around Uniswap's Universal Router. The off-chain router
///         (backend `services/routing`) computes the full `(commands, inputs)` —
///         spanning V2/V3/V4 and any stablecoin/WETH intermediaries — and the
///         contract enforces `minOut` via a balance-delta check on the caller.
@program_id("SwapRouter111111111111111111111111111111111")
contract ISwapRouter {
    function swapExactEthForToken(
        address tokenOut,
        bytes calldata commands,
        bytes[] calldata inputs,
        uint256 minOut
    ) public payable returns (uint256 out) {
        return 0;
    }

    function swapExactTokenForEth(
        address tokenIn,
        uint256 amountIn,
        bytes calldata commands,
        bytes[] calldata inputs,
        uint256 minOut
    ) public returns (uint256 ethOut) {
        return 0;
    }
}