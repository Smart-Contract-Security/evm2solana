// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// @notice AgentRouter mint entry used by distribution vaults (`minXaueOut` slippage guard).
interface IRouter {
    @selector([0x40, 0xc1, 0x0f, 0x19])
    function mint(uint64 xautAmount, uint64 minXaueOut) external returns (uint64 xaueAmount);
}