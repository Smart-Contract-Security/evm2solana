contract NestVaultDepositLogic {
    event Deposit(address caller, address receiver, uint64 assets, uint64 shares);

    function executeDeposit(
        address _caller,
        address _receiver,
        uint64 _assets,
        uint64 _shares,
        address shareToken,
        address assetToken,
        bool _isAuthorized
    ) external {
        emit Deposit(_caller, _receiver, _assets, _shares);
    }
}