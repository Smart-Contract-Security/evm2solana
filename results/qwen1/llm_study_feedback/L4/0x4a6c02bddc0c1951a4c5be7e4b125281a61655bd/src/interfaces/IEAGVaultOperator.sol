// SPDX-License-Identifier: GPL-3.0
pragma solidity 0.8.26;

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

    function oracle() external view returns (address);
    function stakingRouter() external view returns (address);
    function EAGVaultFactory() external view returns (address);
    function feeOperator() external view returns (address);
    function maxVaultBatchSize() external view returns (uint256);
    function getVaultData(address _vault) external view returns (VaultData memory);
    function getVaultDataTimestamp(address _vault) external view returns (uint256);
    function isValidatorRegisteredGlobally(bytes32 _pubkeyHash) external view returns (bool);

    // ═══════════════════════════════════════════
    //        STAKING ROUTER OPERATIONS
    // ═══════════════════════════════════════════

    function registerValidator(bytes32 _pubkeyHash, address _vault, uint256 _depositedAmount) external;

    // ═══════════════════════════════════════════
    //        VAULT FACTORY OPERATIONS
    // ═══════════════════════════════════════════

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

    function updateVaultData(OracleReportParam[] calldata _reportParams) external;

    // ═══════════════════════════════════════════
    //            CLAIM OPERATIONS
    // ═══════════════════════════════════════════

    function claimVault(address _vault) external;
    function claimAllVaults(address[] calldata _vaults) external;

    // ═══════════════════════════════════════════
    //         VALIDATOR WITHDRAWAL
    // ═══════════════════════════════════════════

    function triggerValidatorWithdrawal(
        address _vault,
        bytes calldata _pubkey,
        uint64 _amountInGwei,
        address _excessRefundRecipient
    ) external;

    // ═══════════════════════════════════════════
    //       OWNER: BATCH RATE MANAGEMENT
    // ═══════════════════════════════════════════

    function setVaultServiceRate(address[] calldata _vaults, uint16[] calldata _rates) external;
    function setVaultContributionRateByOwner(address[] calldata _vaults, uint16[] calldata _rates) external;
    function setVaultContributionRateByVaultOwner(address _vault, uint16 _rate) external;

    // ═══════════════════════════════════════════
    //    OWNER: BATCH FEE RECEIVER MANAGEMENT
    // ═══════════════════════════════════════════

    function setVaultServiceFeeReceiver(address[] calldata _vaults, address[] calldata _receivers) external;
    function setVaultContributionFeeReceiver(address[] calldata _vaults, address[] calldata _receivers) external;

    // ═══════════════════════════════════════════
    //          OWNER: ROLE MANAGEMENT
    // ═══════════════════════════════════════════

    function setOracle(address _oracle) external;
    function setFeeOperator(address _feeOperator) external;
    function setMaxVaultBatchSize(uint256 _maxVaultBatchSize) external;
    function setStakingRouter(address _stakingRouter) external;

    // ═══════════════════════════════════════════
    //                  EVENTS
    // ═══════════════════════════════════════════

    event VaultDataUpdated(
        address indexed vault,
        uint256 totalClBalance,
        uint256 onNodeClRewards,
        uint256 batchRewards,
        uint256 withdrawnPrincipalAmount
    );
    event VaultDataInitialized(
        address indexed vault,
        uint16 serviceRate,
        uint16 contributionRate,
        address serviceFeeReceiver,
        address contributionFeeReceiver
    );
    event ValidatorRegistered(address indexed vault, bytes32 indexed pubkeyHash, uint256 depositedAmount);
    event VaultClaimed(address indexed vault);
    event VaultServiceRateSet(address[] vaults, uint16[] rates);
    event VaultContributionRateSetByOwner(address[] vaults, uint16[] rates);
    event VaultContributionRateSetByVaultOwner(address indexed vault, uint16 rate);
    event BatchServiceFeeReceiverSet(address[] vaults, address[] receivers);
    event BatchContributionFeeReceiverSet(address[] vaults, address[] receivers);
    event OracleChanged(address indexed newOracle);
    event StakingRouterChanged(address indexed newStakingRouter);
    event EAGVaultFactoryChanged(address indexed newEAGVaultFactory);
    event MaxVaultBatchSizeChanged(uint256 indexed newMaxVaultBatchSize);
    event FeeOperatorChanged(address indexed newFeeOperator);
}