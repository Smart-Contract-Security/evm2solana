contract NestVaultAdminLogic {
    /*//////////////////////////////////////////////////////////////
                                EVENTS
    //////////////////////////////////////////////////////////////*/

    event SetFee(uint8 f, uint64 oldFeeRate, uint64 oldFeeFlat, uint64 feeRate, uint64 feeFlat);
    event SetMaxFee(uint8 f, uint64 oldMaxFeeRate, uint64 oldMaxFeeFlat, uint64 maxFeeRate, uint64 maxFeeFlat);
    event OperatorRegistryUpdated(address oldOperatorRegistry, address newOperatorRegistry);
    event SetAccountant(address oldAccountant, address newAccountant);
    event FeeClaimed(uint8 f, address receiver, uint64 amount);

    /*//////////////////////////////////////////////////////////////
                          EXECUTE FUNCTIONS
    //////////////////////////////////////////////////////////////*/

    function executeSetOperatorRegistry(address _registry) external {
        emit OperatorRegistryUpdated(address(0), _registry);
    }

    function executeSetAccountant(address _accountant) external {
        emit SetAccountant(address(0), _accountant);
    }

    function executeSetFee(
        uint8 _f,
        uint64 _feeRate,
        uint64 _feeFlat
    ) external {
        emit SetFee(_f, 0, 0, _feeRate, _feeFlat);
    }

    function executeSetMaxFee(
        uint8 _f,
        uint64 _maxFeeRate,
        uint64 _maxFeeFlat
    ) external {
        emit SetMaxFee(_f, 0, 0, _maxFeeRate, _maxFeeFlat);
    }

    function executeClaimFee(
        uint8 _f,
        address _receiver
    ) external returns (uint64 _feeAmount) {
        _feeAmount = 0;
        emit FeeClaimed(_f, _receiver, _feeAmount);
    }
}