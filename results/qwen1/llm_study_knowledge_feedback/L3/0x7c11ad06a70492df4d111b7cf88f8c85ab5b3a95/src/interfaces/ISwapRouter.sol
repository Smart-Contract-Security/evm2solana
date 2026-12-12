import 'solana';

@program_id("SwapRouter111111111111111111111111111111111")
interface ISwapRouter {
    @account(tokenOut)
    function swapExactEthForToken(
        address tokenOut,
        bytes calldata commands,
        bytes[] calldata inputs,
        uint64 minOut
    ) external returns (uint64 out);

    @account(tokenIn)
    function swapExactTokenForEth(
        address tokenIn,
        uint64 amountIn,
        bytes calldata commands,
        bytes[] calldata inputs,
        uint64 minOut
    ) external returns (uint64 ethOut);
}