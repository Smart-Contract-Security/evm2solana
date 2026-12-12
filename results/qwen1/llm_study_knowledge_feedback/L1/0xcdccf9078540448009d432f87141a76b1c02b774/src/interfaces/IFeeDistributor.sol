interface IFeeDistributor {
    event FeeConvertedAndDistributed(
        address liquidToken,
        address beneficiary,
        uint64 rareIn,
        uint64 ethOut,
        uint64 ethBeneficiary,
        uint64 ethProtocol
    );

    event FeeDistributedInRare(
        address liquidToken,
        address beneficiary,
        uint64 rareTotal,
        uint64 rareBeneficiary,
        uint64 rareProtocol,
        bytes32 reason
    );

    event ConversionEnabledUpdated(bool enabled);

    event FeeTransferFailed(address to, uint64 amount, string reason);

    event RareEthPoolKeyUpdated(PoolKey oldKey, PoolKey newKey);

    event BeneficiaryShareBpsUpdated(uint16 oldBps, uint16 newBps);

    event BeneficiaryRegistryUpdated(
        address oldRegistry,
        address newRegistry
    );

    event HookApprovalUpdated(address hook, bool approved);

    event MaxSlippageBpsUpdated(uint16 oldBps, uint16 newBps);

    function totalFeeBPS() external view returns (uint16);

    function protocolFeeRecipient() external view returns (address);

    function quoteFeeBreakdown(
        uint64 grossFee
    ) external view returns (uint64 beneficiaryFee, uint64 protocolFee);

    function distributeFees(
        uint64 grossFee,
        address beneficiaryA,
        address beneficiaryB
    )
        external
        returns (
            uint64 protocolFee,
            uint64 beneficiaryFeeA,
            uint64 beneficiaryFeeB
        );

    function POOL_MANAGER() external view returns (address);

    function RARE_TOKEN() external view returns (address);

    function PROTOCOL_FEE_RECIPIENT() external view returns (address);

    function beneficiaryShareBPS() external view returns (uint16);

    function beneficiaryRegistry() external view returns (address);

    function approvedHooks(address hook) external view returns (bool);

    function maxSlippageBps() external view returns (uint16);

    function conversionEnabled() external view returns (bool);

    function setRareEthPoolKey(PoolKey calldata _rareEthPoolKey) external;

    function setBeneficiaryShareBPS(uint16 _beneficiaryShareBPS) external;

    function setBeneficiaryRegistry(address _beneficiaryRegistry) external;

    function setHookApproval(address hook, bool approved) external;

    function setMaxSlippageBps(uint16 _maxSlippageBps) external;

    function setConversionEnabled(bool _enabled) external;

    function notifyFee(address liquidToken, uint64 rareAmount) external;
}

struct Currency {
    address addr;
}

struct PoolKey {
    Currency currency0;
    Currency currency1;
    uint24 fee;
    int24 tickSpacing;
    address hooks;
}