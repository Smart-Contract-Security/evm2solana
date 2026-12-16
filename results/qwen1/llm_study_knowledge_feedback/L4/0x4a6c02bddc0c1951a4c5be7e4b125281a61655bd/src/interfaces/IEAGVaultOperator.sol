// SPDX-License-Identifier: GPL-3.0

/// @title IEAGVaultOperator - Interface for centralized oracle data and fee management
/// @notice Manages oracle-reported data for all EAGWithdrawVault instances.
///         Stores fee rates, fee receivers, and accounting data per vault.
///         Provides batch management operations and claim settlement.
interface IEAGVaultOperator {

    // ═══════════════════════════════════════════
    //                 STRUCTS
    // ═══════════════════════════════════════════

    /// @notice Complete stored data for a vault, including oracle reports and fee configuration
    struct VaultData {
        uint64 totalPrincipalAmount;
        uint64 totalClBalance;
        uint64 accruedOnNodeClRewards;
        uint64 accruedRewards;
        uint64 accruedWithdrawnPrincipalAmount;
        uint64 accruedServiceFeeAmount;
        uint64 accruedContributionFeeAmount;
        uint16 serviceRate;
        uint16 contributionRate;
        uint64 reportTimestamp;
        address serviceFeeReceiver;
        address contributionFeeReceiver;
    }

    /// @notice Oracle report input parameters for a single vault update
    struct OracleReportParam {
        address vault;
        uint64 currentTotalPrincipalAmount;
        uint64 currentTotalClBalance;
        uint64 currentOnNodeClRewards;
        uint64 batchRewards;
        uint64 batchWithdrawnPrincipalAmount;
        uint64 reportTimestamp;
    }

    // ═══════════════════════════════════════════
    //              VIEW FUNCTIONS
    // ═══════════════════════════════════════════

    /// @notice Returns the oracle address
    function oracle() external view returns (address);
    /// @notice Returns the StakingRouter contract address
    function stakingRouter() external view returns (address);
    /// @notice Returns the EAGVaultFactory contract address
    function EAGVaultFactory() external view returns (address);
    /// @notice Returns the fee operator address
    function feeOperator() external view returns (address);
    /// @notice Returns the max vault batch size
    function maxVaultBatchSize() external view returns (uint64);
    /// @notice Returns the complete stored data for a vault
    /// @param _vault The vault address to query
    function getVaultData(address _vault) external view returns (VaultData memory);
    /// @notice Returns the timestamp of the most recent oracle report for a vault
    /// @param _vault The vault address to query
    function getVaultDataTimestamp(address _vault) external view returns (uint64);
    /// @notice Check whether a validator pubkey has ever been registered globally (any vault).
    /// @param _pubkeyHash The sha256 hash of the validator BLS public key
    function isValidatorRegisteredGlobally(bytes32 _pubkeyHash) external view returns (bool);

    // ═══════════════════════════════════════════
    //        STAKING ROUTER OPERATIONS
    // ═══════════════════════════════════════════

    /// @notice Register a new validator for a vault during the deposit process
    /// @param _pubkeyHash The sha256 hash of the validator BLS public key
    /// @param _vault The vault address
    /// @param _depositedAmount The total deposited amount
    function registerValidator(bytes32 _pubkeyHash, address _vault, uint64 _depositedAmount) external;

    // ═══════════════════════════════════════════
    //        VAULT FACTORY OPERATIONS
    // ═══════════════════════════════════════════

    /// @notice Initialize vault fee data during vault deployment
    /// @param _vault The vault address to initialize
    /// @param _initServiceRate Initial service rate in basis points
    /// @param _initContributionRate Initial contribution rate in basis points
    /// @param _serviceFeeReceiver Initial service fee receiver address
    /// @param _contributionFeeReceiver Initial contribution fee receiver address
    function initializeVaultData(
        address _vault,
        uint16 _initServiceRate,
        uint16 _initContributionRate,
        address _serviceFeeReceiver,
        address _contributionFeeReceiver
    ) external;

    // ═══════════════════════════════════════════
    //          ORACLE WRITE OPERATIONS
    // ═══════════════════════════════════════════

    /// @notice Batch update oracle report data for multiple vaults
    /// @param _reportParams Array of oracle report parameters, pre-sorted by ascending vault address
    function updateVaultData(OracleReportParam[] calldata _reportParams) external;

    // ═══════════════════════════════════════════
    //            CLAIM OPERATIONS
    // ═══════════════════════════════════════════

    /// @notice Claim all funds from a vault (fees to receivers, remainder to vault owner)
    /// @param _vault The vault address to claim from
    function claimVault(address _vault) external;
    /// @notice Claim all funds from multiple vaults (fees to receivers, remainder to vault owner)
    /// @param _vaults Array of vault addresses to claim from, pre-sorted ascending
    function claimAllVaults(address[] calldata _vaults) external;

    // ═══════════════════════════════════════════
    //         VALIDATOR WITHDRAWAL
    // ═══════════════════════════════════════════

    /// @notice Trigger a validator withdrawal via the vault's integration
    /// @param _vault The vault address
    /// @param _pubkey The 48-byte BLS public key of the validator
    /// @param _amountInGwei Withdrawal amount in Gwei (0 = full exit)
    /// @param _excessRefundRecipient Address to receive excess beyond the required fee
    function triggerValidatorWithdrawal(
        address _vault,
        bytes calldata _pubkey,
        uint64 _amountInGwei,
        address _excessRefundRecipient
    ) external;

    // ═══════════════════════════════════════════
    //       OWNER: BATCH RATE MANAGEMENT
    // ═══════════════════════════════════════════

    /// @notice Batch set service fee rates for multiple vaults (settles fees before applying)
    /// @param _vaults Array of vault addresses, pre-sorted ascending
    /// @param _rates Array of new service rates in basis points (length must match `_vaults`)
    function setVaultServiceRate(address[] calldata _vaults, uint16[] calldata _rates) external;

    /// @notice Batch set contribution fee rates for multiple vaults (settles fees before applying)
    /// @param _vaults Array of vault addresses, pre-sorted ascending
    /// @param _rates Array of new contribution rates in basis points (length must match `_vaults`)
    function setVaultContributionRateByOwner(address[] calldata _vaults, uint16[] calldata _rates) external;

    /// @notice Set contribution rate for a single vault by its owner (settles fees before applying)
    /// @param _vault The vault address
    /// @param _rate New contribution rate in basis points
    function setVaultContributionRateByVaultOwner(address _vault, uint16 _rate) external;

    // ═══════════════════════════════════════════
    //    OWNER: BATCH FEE RECEIVER MANAGEMENT
    // ═══════════════════════════════════════════

    /// @notice Batch set service fee receiver addresses for multiple vaults
    /// @param _vaults Array of vault addresses, pre-sorted ascending
    /// @param _receivers Array of new service fee receiver addresses (length must match `_vaults`)
    function setVaultServiceFeeReceiver(address[] calldata _vaults, address[] calldata _receivers) external;

    /// @notice Batch set contribution fee receiver addresses for multiple vaults
    /// @param _vaults Array of vault addresses, pre-sorted ascending
    /// @param _receivers Array of new contribution fee receiver addresses (length must match `_vaults`)
    function setVaultContributionFeeReceiver(address[] calldata _vaults, address[] calldata _receivers) external;

    // ═══════════════════════════════════════════
    //          OWNER: ROLE MANAGEMENT
    // ═══════════════════════════════════════════

    /// @notice Set a new oracle address
    /// @param _oracle The new oracle address
    function setOracle(address _oracle) external;

    /// @notice Set the fee operator address
    /// @param _feeOperator The new fee operator address
    function setFeeOperator(address _feeOperator) external;

    /// @notice Set the max vault batch size
    /// @param _maxVaultBatchSize The new max vault batch size
    function setMaxVaultBatchSize(uint64 _maxVaultBatchSize) external;

    /// @notice Set the StakingRouter contract address
    /// @param _stakingRouter The new StakingRouter address
    function setStakingRouter(address _stakingRouter) external;

    // ═══════════════════════════════════════════
    //                  EVENTS
    // ═══════════════════════════════════════════

    /// @notice Emitted when oracle data is updated for a vault
    event VaultDataUpdated(
        address vault,
        uint64 totalClBalance,
        uint64 onNodeClRewards,
        uint64 batchRewards,
        uint64 withdrawnPrincipalAmount
    );
    /// @notice Emitted when vault fee data is initialized during deployment
    event VaultDataInitialized(
        address vault,
        uint16 serviceRate,
        uint16 contributionRate,
        address serviceFeeReceiver,
        address contributionFeeReceiver
    );
    /// @notice Emitted when a new validator is registered for a vault
    event ValidatorRegistered(address vault, bytes32 pubkeyHash, uint64 depositedAmount);
    /// @notice Emitted when all vault funds are claimed and accounting is reset
    event VaultClaimed(address vault);
    /// @notice Emitted when service rates are batch-updated
    event VaultServiceRateSet(address[] vaults, uint16[] rates);
    /// @notice Emitted when a contribution rate is set by the owner
    event VaultContributionRateSetByOwner(address[] vaults, uint16[] rates);
    /// @notice Emitted when a contribution rate is set by a vault owner
    event VaultContributionRateSetByVaultOwner(address vault, uint16 rate);
    /// @notice Emitted when service fee receivers are batch-updated
    event BatchServiceFeeReceiverSet(address[] vaults, address[] receivers);
    /// @notice Emitted when contribution fee receivers are batch-updated
    event BatchContributionFeeReceiverSet(address[] vaults, address[] receivers);
    /// @notice Emitted when the oracle address is changed
    event OracleChanged(address newOracle);
    /// @notice Emitted when the StakingRouter address is changed
    event StakingRouterChanged(address newStakingRouter);
    /// @notice Emitted when the EAGVaultFactory address is changed
    event EAGVaultFactoryChanged(address newEAGVaultFactory);
    /// @notice Emitted when the max vault batch size is changed
    event MaxVaultBatchSizeChanged(uint64 newMaxVaultBatchSize);
    /// @notice Emitted when the fee operator address is changed
    event FeeOperatorChanged(address newFeeOperator);
}