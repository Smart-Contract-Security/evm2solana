/// @notice Minimal Uniswap V3 SwapRouter02 interface (exactInput only) ported for Solana.
///
/// `path` is a packed V3 route: tokenIn (32) || fee (3) || ... || tokenOut (32).
/// For a direct A->HOUSE swap with the 0.3% pool that's 67 bytes:
///   abi.encodePacked(A, uint24(3000), HOUSE)
/// For a hop A->USDC->HOUSE it's 102 bytes:
///   abi.encodePacked(A, uint24(100), USDC, uint24(3000), HOUSE)
interface ISwapRouter {
    struct ExactInputParams {
        bytes path;
        address recipient;
        uint64 amountIn;
        uint64 amountOutMinimum;
    }

    @account(recipient, writable)
    function exactInput(ExactInputParams calldata params) external returns (uint64 amountOut);
}