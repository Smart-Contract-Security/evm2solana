// SPDX-License-Identifier: MIT

@program_id("11111111111111111111111111111111")
interface IUniswapV2Pair {
    @account(to)
    function skim(address to) external;
}