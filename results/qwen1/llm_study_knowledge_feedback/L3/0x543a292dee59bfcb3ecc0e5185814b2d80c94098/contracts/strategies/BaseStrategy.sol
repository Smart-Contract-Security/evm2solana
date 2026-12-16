abstract contract BaseStrategy {
    bytes32 public STRATEGY_VERSION_HASH;
    address public underlyingAsset;
    address public vault;

    event Deposited(uint64 amount);
    event Withdrawn(uint64 requested, uint64 withdrawn);
    event EmergencyWithdrawn(uint64 withdrawn);

    modifier onlyVault() {
        require(tx.accounts.dataAccount.key == vault, "NotVault");
        _;
    }

    @payer(payer)
    @space(256)
    constructor(address vault_, address asset_, bytes32 strategyVersionHash_) {
        require(vault_ != address(0), "ZeroAddress");
        require(asset_ != address(0), "ZeroAddress");
        require(strategyVersionHash_ != bytes32(0), "ZeroAmount");
        vault = vault_;
        underlyingAsset = asset_;
        STRATEGY_VERSION_HASH = strategyVersionHash_;
    }

    function asset() external view returns (address) {
        return underlyingAsset;
    }

    function withdrawalDelay() external view virtual returns (uint64) {
        return 0;
    }

    function balanceOf() external view virtual returns (uint64);

    function currentAPY() external view virtual returns (uint64);

    function harvestable() external view virtual returns (uint64);

    function deposit(uint64 amount) external virtual onlyVault {
        require(amount > 0, "ZeroAmount");
        _deposit(amount);
        emit Deposited(amount);
    }

    function withdraw(uint64 amount) external virtual onlyVault returns (uint64 withdrawn) {
        require(amount > 0, "ZeroAmount");
        withdrawn = _withdraw(amount);
        emit Withdrawn(amount, withdrawn);
    }

    function emergencyWithdraw() external virtual onlyVault returns (uint64 withdrawn) {
        withdrawn = _emergencyWithdraw();
        emit EmergencyWithdrawn(withdrawn);
    }

    function _deposit(uint64 amount) internal virtual;

    function _withdraw(uint64 amount) internal virtual returns (uint64 withdrawn);

    function _emergencyWithdraw() internal virtual returns (uint64 withdrawn);
}