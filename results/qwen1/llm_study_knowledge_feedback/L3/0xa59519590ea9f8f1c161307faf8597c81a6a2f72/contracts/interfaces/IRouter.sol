// SPDX-License-Identifier: MIT

/// @notice AgentRouter mint entry used by distribution vaults (`minXaueOut` slippage guard).
@program_id("11111111111111111111111111111111")
interface IRouter {
    @account(routerDataAccount)
    function mint(uint64 xautAmount, uint64 minXaueOut) external returns (uint64 xaueAmount);
}