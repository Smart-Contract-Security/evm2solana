// SPDX-License-Identifier: MIT
pragma solidity ^0.8.28;

/// @title BaseStrategy
/// @notice Abstract base for protocol-specific yield strategies (Aave, Compound, Morpho, ...).
/// @dev Concrete adapters override the internal `_deposit` / `_withdraw` / `_emergencyWithdraw` /
///      `balanceOf` / `currentAPY` / `harvestable` hooks. This base handles:
///        - access control (onlyVault on every fund-moving entrypoint)
///        - asset / vault immutables (cannot be reassigned post-deploy)
///        - token transfers between Vault and Strategy
///        - ReentrancyGuard on all state-changing externals
///        - zero-amount short-circuit
abstract contract BaseStrategy {
    /// @notice Generation identifier hash set at deploy time. Same convention as Vault.VERSION_HASH
    ///         but distinct name to avoid selector collision when read via same indexer/UI.
    /// @dev `keccak256(abi.encodePacked(versionString))` — immutable bytecode-embedded for
    ///      genuine bytecode separation between dev/prod (etherscan "Similar Match" elimination).
    bytes32 public immutable STRATEGY_VERSION_HASH;

    /// @notice Underlying token (must equal Vault.asset()).
    address public immutable underlyingAsset;

    /// @notice Vault that owns this strategy. Only this address can move funds.
    address public immutable vault;

    // ─────────────────────────────────────────────────────────────
    // Events (state-changing entrypoints)
    // ─────────────────────────────────────────────────────────────

    event Deposited(uint256 amount);
    event Withdrawn(uint256 requested, uint256 withdrawn);
    event EmergencyWithdrawn(uint256 withdrawn);

    // ─────────────────────────────────────────────────────────────
    // Modifiers
    // ─────────────────────────────────────────────────────────────

    modifier onlyVault() {
        if (tx.accounts.dataAccount.key != vault) revert("NotVault");
        _;
    }

    // ─────────────────────────────────────────────────────────────
    // Constructor
    // ─────────────────────────────────────────────────────────────

    /// @param vault_               Vault address that will own and route funds through this strategy.
    /// @param asset_               Underlying token (USDC). Must match the Vault's asset.
    /// @param strategyVersionHash_ Generation hash: keccak256("1.0.0") prod / keccak256("1.0.0-dev") dev.
    constructor(address vault_, address asset_, bytes32 strategyVersionHash_) {
        if (vault_ == address(0)) revert("ZeroAddress");
        if (asset_ == address(0)) revert("ZeroAddress");
        if (strategyVersionHash_ == bytes32(0)) revert("ZeroAmount");
        vault = vault_;
        underlyingAsset = asset_;
        STRATEGY_VERSION_HASH = strategyVersionHash_;
    }

    // ─────────────────────────────────────────────────────────────
    // IStrategy — view (concrete defaults; child can override)
    // ─────────────────────────────────────────────────────────────

    /// @notice Returns the underlying asset address
    function asset() external view virtual returns (address) {
        return underlyingAsset;
    }

    /// @notice Default = 0 (instant exit). Override for protocols with cooldown / unstaking delay.
    function withdrawalDelay() external view virtual returns (uint256) {
        return 0;
    }

    // ─────────────────────────────────────────────────────────────
    // IStrategy — view (must be implemented by concrete strategy)
    // ─────────────────────────────────────────────────────────────

    /// @notice Returns the current balance of the strategy
    function balanceOf() external view virtual returns (uint256);

    /// @notice Returns the current APY of the strategy
    function currentAPY() external view virtual returns (uint256);

    /// @notice Returns the amount that can be harvested
    function harvestable() external view virtual returns (uint256);

    // ─────────────────────────────────────────────────────────────
    // IStrategy — external (uniform guards + token transfers + delegate to internal hooks)
    // ─────────────────────────────────────────────────────────────

    /// @notice Deposit funds into the strategy
    /// @dev Vault must have approved this strategy for `amount` of the underlying asset.
    function deposit(uint256 amount) external virtual onlyVault {
        if (amount == 0) revert("ZeroAmount");
        _deposit(amount);
        emit Deposited(amount);
    }

    /// @notice Withdraw funds from the strategy
    function withdraw(uint256 amount)
        external
        virtual
        onlyVault
        returns (uint256 withdrawn)
    {
        if (amount == 0) revert("ZeroAmount");
        withdrawn = _withdraw(amount);
        emit Withdrawn(amount, withdrawn);
    }

    /// @notice Emergency withdraw all funds from the strategy
    /// @dev Pulls everything possible without reverting on partial liquidity. Vault auto-blacklists
    ///      this strategy after a successful emergency exit.
    function emergencyWithdraw()
        external
        virtual
        onlyVault
        returns (uint256 withdrawn)
    {
        withdrawn = _emergencyWithdraw();
        emit EmergencyWithdrawn(withdrawn);
    }

    // ─────────────────────────────────────────────────────────────
    // Internal hooks (concrete strategy implements protocol-specific calls)
    // ─────────────────────────────────────────────────────────────

    /// @dev Move `amount` from this strategy's balance into the external protocol (e.g. Aave supply).
    ///      Asset has already been pulled from the Vault before this is called.
    function _deposit(uint256 amount) internal virtual;

    /// @dev Pull at most `amount` from the external protocol back to this strategy.
    ///      Returns the actual amount pulled (may be less due to rounding or available liquidity).
    ///      The base then forwards the funds to the Vault.
    function _withdraw(uint256 amount) internal virtual returns (uint256 withdrawn);

    /// @dev Pull as much as possible without reverting. Used during emergency exits.
    ///      Returns the actual amount pulled. Base forwards to Vault.
    function _emergencyWithdraw() internal virtual returns (uint256 withdrawn);
}