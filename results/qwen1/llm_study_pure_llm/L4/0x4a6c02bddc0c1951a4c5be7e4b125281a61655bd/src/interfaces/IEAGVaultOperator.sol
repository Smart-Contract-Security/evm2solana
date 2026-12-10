// SPDX-License-Identifier: GPL-3.0
pragma solidity 0.8.26;

/// @title IEAGVaultOperator - Interface for centralized oracle data and fee management
/// @notice Manages oracle-reported data for all EAGWithdrawVault instances.
///         Stores fee rates, fee receivers, and accounting data per vault.
///         Provides batch management operations and claim settlement.
@program_id("EAGVau1tOperator11111111111111111111111111111")
interface IEAGVaultOperator {

    // ═══════════════════════════════════════════
    //                 STRUCTS
    // ═══════════════════════════════════════════

    /// @notice Complete stored data for a vault, including oracle reports and fee configuration
    struct VaultData {
        uint256 totalPrincipalAmount;
        uint256 totalClBalance;
        uint256 accruedOnNodeClRewards;
        uint256 accruedRewards;
        uint256 accruedWithdrawnPrincipalAmount;
        uint256 accruedServiceFeeAmount;
        uint256 accruedContributionFeeAmount;
        uint16  serviceRate;
        uint16  contributionRate;
        uint64  reportTimestamp;
        address serviceFeeReceiver;
        address contributionFeeReceiver;
    }

    /// @notice Oracle report input parameters for a single vault update
    struct OracleReportParam {
        address vault;
        uint256 currentTotalPrincipalAmount;
        uint256 currentTotalClBalance;
        uint256 currentOnNodeClRewards;
        uint256 batchRewards;
        uint256 batchWithdrawnPrincipalAmount;
        uint256 reportTimestamp;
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
    function maxVaultBatchSize() external view returns (uint256);
    /// @notice Returns the complete stored data for a vault
    function getVaultData(address _vault) external view returns (VaultData memory);
    /// @notice Returns the timestamp of the most recent oracle report for a vault
    function getVaultDataTimestamp(address _vault) external view returns (uint256);
    /// @notice Check whether a validator pubkey has ever been registered globally (any vault).
    function isValidatorRegisteredGlobally(bytes32 _pubkeyHash) external view returns (bool);

    // ═══════════════════════════════════════════
    //        STAKING ROUTER OPERATIONS
    // ═══════════════════════════════════════════

    /// @notice Register a new validator for a vault during the deposit process
    function registerValidator(bytes32 _pubkeyHash, address _vault, uint256 _depositedAmount) external;

    // ═══════════════════════════════════════════
    //        VAULT FACTORY OPERATIONS
    // ═══════════════════════════════════════════

    /// @notice Initialize vault fee data during vault deployment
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
    function updateVaultData(OracleReportParam[] calldata _reportParams) external;

    // ═══════════════════════════════════════════
    //            CLAIM OPERATIONS
    // ═══════════════════════════════════════════

    /// @notice Claim all funds from a vault (fees to receivers, remainder to vault owner)
    function claimVault(address _vault) external;
    /// @notice Claim all funds from multiple vaults (fees to receivers, remainder to vault owner)
    function claimAllVaults(address[] calldata _vaults) external;

    // ═══════════════════════════════════════════
    //         VALIDATOR WITHDRAWAL
    // ═══════════════════════════════════════════

    /// @notice Trigger a validator withdrawal via the vault's EIP-7002 integration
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
    function setVaultServiceRate(address[] calldata _vaults, uint16[] calldata _rates) external;

    /// @notice Batch set contribution fee rates for multiple vaults (settles fees before applying)
    function setVaultContributionRateByOwner(address[] calldata _vaults, uint16[] calldata _rates) external;

    /// @notice Set contribution rate for a single vault by its owner (settles fees before applying)
    function setVaultContributionRateByVaultOwner(address _vault, uint16 _rate) external;

    // ═══════════════════════════════════════════
    //    OWNER: BATCH FEE RECEIVER MANAGEMENT
    // ═══════════════════════════════════════════

    /// @notice Batch set service fee receiver addresses for multiple vaults
    function setVaultServiceFeeReceiver(address[] calldata _vaults, address[] calldata _receivers) external;

    /// @notice Batch set contribution fee receiver addresses for multiple vaults
    function setVaultContributionFeeReceiver(address[] calldata _vaults, address[] calldata _receivers) external;

    // ═══════════════════════════════════════════
    //          OWNER: ROLE MANAGEMENT
    // ═══════════════════════════════════════════

    /// @notice Set a new oracle address
    function setOracle(address _oracle) external;

    /// @notice Set the fee operator address
    function setFeeOperator(address _feeOperator) external;

    /// @notice Set the max vault batch size
    function setMaxVaultBatchSize(uint256 _maxVaultBatchSize) external;

    /// @notice Set the StakingRouter contract address
    function setStakingRouter(address _stakingRouter) external;

    // ═══════════════════════════════════════════
    //                  EVENTS
    // ═══════════════════════════════════════════

    /// @notice Emitted when oracle data is updated for a vault
    event VaultDataUpdated(
        address indexed vault,
        uint256 totalClBalance,
        uint256 onNodeClRewards,
        uint256 batchRewards,
        uint256 withdrawnPrincipalAmount
    );
    /// @notice Emitted when vault fee data is initialized during deployment
    event VaultDataInitialized(
        address indexed vault,
        uint16 serviceRate,
        uint16 contributionRate,
        address serviceFeeReceiver,
        address contributionFeeReceiver
    );
    /// @notice Emitted when a new validator is registered for a vault
    event ValidatorRegistered(address indexed vault, bytes32 indexed pubkeyHash, uint256 depositedAmount);
    /// @notice Emitted when all vault funds are claimed and accounting is reset
    event VaultClaimed(address indexed vault);
    /// @notice Emitted when service rates are batch-updated
    event VaultServiceRateSet(address[] vaults, uint16[] rates);
    /// @notice Emitted when a contribution rate is set by the owner
    event VaultContributionRateSetByOwner(address[] vaults, uint16[] rates);
    /// @notice Emitted when a contribution rate is set by a vault owner
    event VaultContributionRateSetByVaultOwner(address indexed vault, uint16 rate);
    /// @notice Emitted when service fee receivers are batch-updated
    event BatchServiceFeeReceiverSet(address[] vaults, address[] receivers);
    /// @notice Emitted when contribution fee receivers are batch-updated
    event BatchContributionFeeReceiverSet(address[] vaults, address[] receivers);
    /// @notice Emitted when the oracle address is changed
    event OracleChanged(address indexed newOracle);
    /// @notice Emitted when the StakingRouter address is changed
    event StakingRouterChanged(address indexed newStakingRouter);
    /// @notice Emitted when the EAGVaultFactory address is changed
    event EAGVaultFactoryChanged(address indexed newEAGVaultFactory);
    /// @notice Emitted when the max vault batch size is changed
    event MaxVaultBatchSizeChanged(uint256 indexed newMaxVaultBatchSize);
    /// @notice Emitted when the fee operator address is changed
    event FeeOperatorChanged(address indexed newFeeOperator);
}