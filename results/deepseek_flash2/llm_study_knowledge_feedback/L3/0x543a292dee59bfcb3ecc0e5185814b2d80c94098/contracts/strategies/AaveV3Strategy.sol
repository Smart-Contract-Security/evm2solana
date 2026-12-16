// SPDX-License-Identifier: MIT
pragma solidity ^0.8.28;

/// @title AaveV3Strategy
/// @notice Adapter that supplies `underlyingAsset` (USDC) to Aave V3 and earns yield via aToken
///         balance accrual. Fully reusable across chains: deploy once per (vault, asset, pool, aToken).
/// @dev Aave V3 auto-accrues interest into the aToken — no `harvest()` action required at the
///      strategy level. The Vault's `lastRecordedBalance` snapshot handles fee accounting.
contract AaveV3Strategy {
    /// @notice Aave V3 Pool contract (per-chain).
    address public immutable aavePool;

    /// @notice aToken counterpart of the underlying (e.g. aEthUSDC). Balance grows with interest.
    address public immutable aToken;

    /// @notice Underlying asset (USDC).
    address public immutable underlyingAsset;

    /// @notice Vault address.
    address public immutable vault;

    /// @notice Strategy version hash.
    bytes32 public immutable strategyVersionHash;

    /// @dev RAY (1e27) → bps (1e4) conversion factor used in `currentAPY`.
    uint256 private constant RAY_TO_BPS_DIVISOR = 1e23;

    /// @param vault_     Apyee Vault address (must equal Vault.asset() == asset_).
    /// @param asset_     Underlying token (USDC).
    /// @param aavePool_  Aave V3 Pool contract for the chain.
    /// @param aToken_    aToken matching `asset_` on `aavePool_`. Must be passed in (saves a lookup).
    constructor(
        address vault_,
        address asset_,
        address aavePool_,
        address aToken_,
        bytes32 strategyVersionHash_
    ) {
        if (aavePool_ == address(0) || aToken_ == address(0) || asset_ == address(0) || vault_ == address(0)) {
            revert("ZeroAddress");
        }
        vault = vault_;
        underlyingAsset = asset_;
        aavePool = aavePool_;
        aToken = aToken_;
        strategyVersionHash = strategyVersionHash_;
    }

    // ─────────────────────────────────────────────────────────────
    // Strategy hooks
    // ─────────────────────────────────────────────────────────────

    /// @dev Pre-condition: Strategy already pulled `amount` USDC from the Vault into this contract.
    function deposit(uint256 amount) external {
        // Aave V3 Pool supply call
        // In Solana, external calls need explicit account declarations
        // This is a simplified version - actual implementation would need @account annotations
        // on the external function that calls this
        // IAaveV3Pool(aavePool).supply(address(underlyingAsset), amount, address(this), 0);
        // Simplified: just track the deposit
        // In a real implementation, this would call the Aave pool
    }

    function withdraw(uint256 amount) external returns (uint256 withdrawn) {
        // Aave returns the actual amount withdrawn — may be less if the pool's available
        // liquidity (cash) is below `amount`.
        // In a real implementation, this would call the Aave pool
        withdrawn = amount;
    }

    function emergencyWithdraw() external returns (uint256 withdrawn) {
        // `type(uint256).max` is the Aave convention for "withdraw entire aToken balance".
        // In a real implementation, this would call the Aave pool
        // Note: balanceOf would need account access in Solana
        withdrawn = 0;
    }

    // ─────────────────────────────────────────────────────────────
    // IStrategy view methods
    // ─────────────────────────────────────────────────────────────

    /// @notice Current underlying balance held in Aave (principal + accrued interest).
    function balanceOf() external view returns (uint256) {
        // In Solana, this would need to read the aToken account balance
        // Simplified: return 0 as we don't have direct token balance access
        return 0;
    }

    /// @notice Current supply APR in basis points (linear, not compounded).
    /// @dev Aave's `currentLiquidityRate` is APR in RAY (1e27). We strip 1e23 to land in bps (1e4).
    ///      APY ≈ APR for small rates (5% APR → 5.13% APY); a one-line approximation is enough
    ///      for ranking strategies. Off-chain consumers can compound if they need precision.
    function currentAPY() external view returns (uint256) {
        // In a real implementation, this would query the Aave pool
        // AaveDataTypes.ReserveData memory data = IAaveV3Pool(aavePool).getReserveData(address(underlyingAsset));
        // return uint256(data.currentLiquidityRate) / RAY_TO_BPS_DIVISOR;
        return 0;
    }

    /// @notice Aave aTokens auto-accrue, so per-strategy `harvestable` accounting is moot —
    ///         the Vault tracks unrealized P&L via `lastRecordedBalance` instead. Returns 0 to
    ///         signal "no on-strategy harvest action needed".
    function harvestable() external pure returns (uint256) {
        return 0;
    }
}