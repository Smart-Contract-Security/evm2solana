contract AaveV3Strategy {
    address public immutable vault;
    address public immutable underlyingAsset;
    address public immutable aavePool;
    address public immutable aToken;
    bytes32 public immutable strategyVersionHash;

    uint64 private constant RAY_TO_BPS_DIVISOR = 1000000000000000000;

    struct ReserveData {
        uint64 currentLiquidityRate;
    }

    constructor(
        address vault_,
        address asset_,
        address aavePool_,
        address aToken_,
        bytes32 strategyVersionHash_
    ) {
        require(aavePool_ != address(0));
        require(aToken_ != address(0));
        vault = vault_;
        underlyingAsset = asset_;
        aavePool = aavePool_;
        aToken = aToken_;
        strategyVersionHash = strategyVersionHash_;
    }

    function _deposit(uint64 amount) internal {
        // Solana: external calls require explicit accounts via annotations.
        // Actual Aave V3 supply call would be implemented via CPI here.
    }

    function _withdraw(uint64 amount) internal returns (uint64 withdrawn) {
        // Solana: external calls require explicit accounts via annotations.
        // Actual Aave V3 withdraw call would be implemented via CPI here.
        withdrawn = amount;
    }

    function _emergencyWithdraw() internal returns (uint64 withdrawn) {
        uint64 bal = balanceOf();
        if (bal == 0) return 0;
        withdrawn = _withdraw(type(uint64).max);
    }

    function balanceOf() public view returns (uint64) {
        // On Solana, token balances are read from SPL Token AccountInfo data, not via ERC-20 calls.
        return 0;
    }

    function currentAPY() external view returns (uint64) {
        // On Solana, reserve data is read from program account state, not via external contract calls.
        return 0;
    }

    function harvestable() external pure returns (uint64) {
        return 0;
    }
}