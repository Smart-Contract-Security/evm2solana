// SPDX-License-Identifier: MIT
pragma solidity ^0.8.28;

interface IERC20 {
    function totalSupply() external view returns (uint256);
    function balanceOf(address account) external view returns (uint256);
    function transfer(address to, uint256 amount) external returns (bool);
    function allowance(address owner, address spender) external view returns (uint256);
    function approve(address spender, uint256 amount) external returns (bool);
    function transferFrom(address from, address to, uint256 amount) external returns (bool);
}

library SafeERC20 {
    function forceApprove(IERC20 token, address spender, uint256 value) internal {
        token.approve(spender, value);
    }
}

library AaveDataTypes {
    struct ReserveData {
        uint256 currentLiquidityRate;
    }
}

interface IAaveV3Pool {
    function supply(address asset, uint256 amount, address onBehalfOf, uint16 referralCode) external;
    function withdraw(address asset, uint256 amount, address to) external returns (uint256);
    function getReserveData(address asset) external view returns (AaveDataTypes.ReserveData memory);
}

library Errors {
    error ZeroAddress();
}

abstract contract BaseStrategy {
    using SafeERC20 for IERC20;

    IERC20 public underlyingAsset;
    address public vault;
    bytes32 public strategyVersionHash;

    constructor(
        address vault_,
        address asset_,
        bytes32 strategyVersionHash_
    ) {
        vault = vault_;
        underlyingAsset = IERC20(asset_);
        strategyVersionHash = strategyVersionHash_;
    }

    function _deposit(uint256 amount) internal virtual;
    function _withdraw(uint256 amount) internal virtual returns (uint256);
    function _emergencyWithdraw() internal virtual returns (uint256);
    function balanceOf() external view virtual returns (uint256);
    function currentAPY() external view virtual returns (uint256);
    function harvestable() external view virtual returns (uint256);
}

/// @title AaveV3Strategy
/// @notice Adapter that supplies `underlyingAsset` (USDC) to Aave V3 and earns yield via aToken
///         balance accrual. Fully reusable across chains: deploy once per (vault, asset, pool, aToken).
/// @dev Aave V3 auto-accrues interest into the aToken — no `harvest()` action required at the
///      strategy level. The Vault's `lastRecordedBalance` snapshot handles fee accounting.
@program_id("11111111111111111111111111111111")
contract AaveV3Strategy is BaseStrategy {
    using SafeERC20 for IERC20;

    /// @notice Aave V3 Pool contract (per-chain).
    @account(true)
    IAaveV3Pool public aavePool;

    /// @notice aToken counterpart of the underlying (e.g. aEthUSDC). Balance grows with interest.
    @account(true)
    IERC20 public aToken;

    /// @dev RAY (1e27) → bps (1e4) conversion factor used in `currentAPY`.
    uint256 private constant RAY_TO_BPS_DIVISOR = 1e23;

    /// @param vault_     Apyee Vault address (must equal Vault.asset() == asset_).
    /// @param asset_     Underlying token (USDC).
    /// @param aavePool_  Aave V3 Pool contract for the chain.
    /// @param aToken_    aToken matching `asset_` on `aavePool_`. Must be passed in (saves a lookup).
    @payer(payer)
    constructor(
        @account(true) address vault_,
        @account(true) address asset_,
        @account(true) address aavePool_,
        @account(true) address aToken_,
        bytes32 strategyVersionHash_,
        @account(true) address payer
    ) BaseStrategy(vault_, asset_, strategyVersionHash_) {
        if (aavePool_ == address(0) || aToken_ == address(0)) revert Errors.ZeroAddress();
        aavePool = IAaveV3Pool(aavePool_);
        aToken = IERC20(aToken_);

        // One-shot infinite approval so each `_deposit` skips the per-call approve.
        // Safe for trusted protocol contracts; Aave V3 Pool is immutable and audited.
        underlyingAsset.forceApprove(aavePool_, type(uint256).max);
    }

    // ─────────────────────────────────────────────────────────────
    // BaseStrategy hooks
    // ─────────────────────────────────────────────────────────────

    /// @inheritdoc BaseStrategy
    /// @dev Pre-condition: BaseStrategy already pulled `amount` USDC from the Vault into this contract.
    function _deposit(uint256 amount) internal override {
        aavePool.supply(address(underlyingAsset), amount, address(this), 0);
    }

    /// @inheritdoc BaseStrategy
    function _withdraw(uint256 amount) internal override returns (uint256 withdrawn) {
        // Aave returns the actual amount withdrawn — may be less if the pool's available
        // liquidity (cash) is below `amount`. BaseStrategy forwards `withdrawn` to the Vault.
        withdrawn = aavePool.withdraw(address(underlyingAsset), amount, address(this));
    }

    /// @inheritdoc BaseStrategy
    function _emergencyWithdraw() internal override returns (uint256 withdrawn) {
        // `type(uint256).max` is the Aave convention for "withdraw entire aToken balance".
        // If the pool is partially illiquid, this returns whatever could be withdrawn rather
        // than reverting — exactly the behavior emergencyWithdraw needs (best-effort exit).
        uint256 bal = aToken.balanceOf(address(this));
        if (bal == 0) return 0;
        withdrawn = aavePool.withdraw(address(underlyingAsset), type(uint256).max, address(this));
    }

    // ─────────────────────────────────────────────────────────────
    // IStrategy view methods
    // ─────────────────────────────────────────────────────────────

    /// @notice Current underlying balance held in Aave (principal + accrued interest).
    function balanceOf() external view override returns (uint256) {
        return aToken.balanceOf(address(this));
    }

    /// @notice Current supply APR in basis points (linear, not compounded).
    /// @dev Aave's `currentLiquidityRate` is APR in RAY (1e27). We strip 1e23 to land in bps (1e4).
    ///      APY ≈ APR for small rates (5% APR → 5.13% APY); a one-line approximation is enough
    ///      for ranking strategies. Off-chain consumers can compound if they need precision.
    function currentAPY() external view override returns (uint256) {
        AaveDataTypes.ReserveData memory data = aavePool.getReserveData(address(underlyingAsset));
        return uint256(data.currentLiquidityRate) / RAY_TO_BPS_DIVISOR;
    }

    /// @notice Aave aTokens auto-accrue, so per-strategy `harvestable` accounting is moot —
    ///         the Vault tracks unrealized P&L via `lastRecordedBalance` instead. Returns 0 to
    ///         signal "no on-strategy harvest action needed".
    function harvestable() external pure override returns (uint256) {
        return 0;
    }
}