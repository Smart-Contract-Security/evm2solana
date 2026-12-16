// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.13;

struct HooksConfig {
    bool enableHookAdjustedAmounts;
    bool shouldCallBeforeInitialize;
    bool shouldCallAfterInitialize;
    bool shouldCallComputeDynamicSwapFee;
    bool shouldCallBeforeSwap;
    bool shouldCallAfterSwap;
    bool shouldCallBeforeAddLiquidity;
    bool shouldCallAfterAddLiquidity;
    bool shouldCallBeforeRemoveLiquidity;
    bool shouldCallAfterRemoveLiquidity;
    address hooksContract;
}

enum TokenType {
    STANDARD,
    WITH_RATE
}

struct TokenInfo {
    TokenType tokenType;
    address rateProvider;
    bool paysYieldFees;
}

struct PoolData {
    bytes32 poolConfigBits;
    address[] tokens;
    TokenInfo[] tokenInfo;
    uint256[] balancesRaw;
    uint256[] balancesLiveScaled18;
    uint256[] tokenRates;
    uint256[] decimalScalingFactors;
}

enum AddLiquidityKind {
    PROPORTIONAL,
    UNBALANCED,
    SINGLE_TOKEN_EXACT_OUT,
    DONATION,
    CUSTOM
}

enum RemoveLiquidityKind {
    PROPORTIONAL,
    SINGLE_TOKEN_EXACT_IN,
    SINGLE_TOKEN_EXACT_OUT,
    CUSTOM
}

@program_id("Vau1t11111111111111111111111111111111111111")
contract Vault {
    event Swap(
        address indexed pool,
        address indexed tokenIn,
        address indexed tokenOut,
        uint256 amountIn,
        uint256 amountOut,
        uint256 swapFeePercentage,
        uint256 swapFeeAmount
    );

    event LiquidityAdded(
        address indexed pool,
        address indexed liquidityProvider,
        AddLiquidityKind indexed kind,
        uint256 totalSupply,
        uint256[] amountsAddedRaw,
        uint256[] swapFeeAmountsRaw
    );

    event LiquidityRemoved(
        address indexed pool,
        address indexed liquidityProvider,
        RemoveLiquidityKind indexed kind,
        uint256 totalSupply,
        uint256[] amountsRemovedRaw,
        uint256[] swapFeeAmountsRaw
    );

    event PoolPausedStateChanged(address indexed pool, bool paused);
    event SwapFeePercentageChanged(address indexed pool, uint256 swapFeePercentage);
    event VaultAuxiliary(address indexed pool, bytes32 indexed eventKey, bytes eventData);

    error AmountGivenZero();
    error CannotSwapSameToken();
    error TokenNotRegistered(address token);
    error SwapLimit(uint256 amount, uint256 limit);
    error HookAdjustedSwapLimit(uint256 amount, uint256 limit);
    error TradeAmountTooSmall();

    function isVaultPaused() external view returns (bool vaultPaused) {
        return false;
    }

    function isPoolInitialized(address pool) external view returns (bool initialized) {
        return false;
    }

    function isPoolPaused(address pool) external view returns (bool poolPaused) {
        return false;
    }

    function getPoolTokens(address pool) external view returns (address[] memory tokens) {
        return new address[](0);
    }

    function getPoolData(address pool) external view returns (PoolData memory poolData) {
        return poolData;
    }

    function getPoolTokenInfo(address pool)
        external
        view
        returns (
            address[] memory tokens,
            TokenInfo[] memory tokenInfo,
            uint256[] memory balancesRaw,
            uint256[] memory lastBalancesLiveScaled18
        )
    {
        tokens = new address[](0);
        tokenInfo = new TokenInfo[](0);
        balancesRaw = new uint256[](0);
        lastBalancesLiveScaled18 = new uint256[](0);
    }

    function getStaticSwapFeePercentage(address pool) external view returns (uint256 swapFeePercentage) {
        return 0;
    }

    function getHooksConfig(address pool) external view returns (HooksConfig memory hooksConfig) {
        return hooksConfig;
    }

    function areBuffersPaused() external view returns (bool) {
        return false;
    }

    function getBufferBalance(address wrappedToken)
        external
        view
        returns (uint256 underlyingBalanceRaw, uint256 wrappedBalanceRaw)
    {
        return (0, 0);
    }

    function isERC4626BufferInitialized(address wrappedToken) external view returns (bool) {
        return false;
    }
}