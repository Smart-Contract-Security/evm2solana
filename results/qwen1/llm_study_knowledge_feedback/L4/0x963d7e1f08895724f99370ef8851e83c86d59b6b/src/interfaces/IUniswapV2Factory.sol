// SPDX-License-Identifier: MIT

interface IUniswapV2Factory {
    @account(tokenA)
    @account(tokenB)
    @mutableSigner(pair)
    function createPair(address tokenA, address tokenB) external returns (address pair);

    @account(tokenA)
    @account(tokenB)
    @account(pair)
    function getPair(address tokenA, address tokenB) external view returns (address pair);
}