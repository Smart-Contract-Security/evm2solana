// SPDX-License-Identifier: GPL-3.0

interface IDepositContract {
    function deposit(
        bytes calldata pubkey,
        bytes calldata withdrawal_credentials,
        bytes calldata signature,
        bytes32 deposit_data_root
    ) external;
}

/// @title IEAGStakingRouter - Interface for the unified staking entry point
/// @notice Defines the interface for user deposits, deposit data management,
///         and global configuration of the staking system.
///         Each user gets a dedicated EAGWithdrawVault deployed via CREATE2.
@program_id("EAGStakingRouter111111111111111111111111111111111")
interface IEAGStakingRouter {

    // ═══════════════════════════════════════════
    //                 STRUCTS
    // ═══════════════════════════════════════════

    /// @notice Pre-registered deposit data for validator activation
    /// @param pubkey Validator BLS public key (48 bytes)
    /// @param signature BLS signature over the deposit message (96 bytes)
    /// @param depositDataRoot SSZ hash tree root of the deposit data
    struct PreDepositData {
        bytes pubkey;
        bytes signature;
        bytes32 depositDataRoot;
    }

    // ═══════════════════════════════════════════
    //              VIEW FUNCTIONS
    // ═══════════════════════════════════════════

    /// @notice Returns the Beacon Chain deposit contract reference
    @account(depositContract)
    function DEPOSIT_CONTRACT() external view returns (address);
    /// @notice Returns the EAGVaultFactory contract address
    @account(eagVaultFactory)
    function EAGVaultFactory() external view returns (address);
    /// @notice Returns the operator address responsible for deposit data management
    @account(operatorAccount)
    function operator() external view returns (address);
    /// @notice Returns the EAGVaultOperator contract address
    @account(vaultOperatorAccount)
    function vaultOperator() external view returns (address);
    /// @notice Returns the next vault index to be assigned on new user deposit
    @account(dataAccount)
    function nextVaultIndex() external view returns (uint64);
    /// @notice Returns the maximum number of deposit data entries per addDepositData call (0 = no limit)
    @account(dataAccount)
    function maxDepositDataCountPerCall() external view returns (uint64);
    /// @notice Returns the vault address bound to a user (zero if none)
    /// @param _user The user address to query
    @account(dataAccount)
    function getUserVault(address _user) external view returns (address);
    /// @notice Returns the number of unused deposit data entries for a vault
    /// @param _vaultIndex The vault index to query
    @account(dataAccount)
    function availableDepositDataCount(uint64 _vaultIndex) external view returns (uint64);

    // ═══════════════════════════════════════════
    //            USER OPERATIONS
    // ═══════════════════════════════════════════

    /// @notice Stake ETH to activate a new validator; deploys a vault for first-time users
    /// @dev Consumes one pre-registered deposit data entry per call.
    ///      Callable by: any user | Checks: whenNotPaused, nonReentrant
    @mutableSigner(user)
    @mutableAccount(dataAccount)
    @mutableAccount(vault)
    @account(depositContract)
    function deposit() external;

    /// @notice Top up an existing validator with additional ETH.
    /// @dev Callable by: any address that already owns a vault | Checks: whenNotPaused,
    ///      nonReentrant, basic deposit-amount/length sanity.
    /// @param _pubkey The 48-byte BLS public key of the target validator
    @mutableSigner(user)
    @mutableAccount(dataAccount)
    @mutableAccount(vault)
    @account(depositContract)
    function topUp(bytes calldata _pubkey) external;

    // ═══════════════════════════════════════════
    //          VAULT CALLBACK
    // ═══════════════════════════════════════════

    /// @notice Synchronize the router's `userVaults` / `userVaultIndex` bookkeeping after
    ///         a vault completes a 2-step ownership transfer.
    /// @param _oldOwner The vault's previous owner (whose router mapping is cleared)
    /// @param _newOwner The vault's new owner (whose router mapping is populated)
    @signer(vault)
    @mutableAccount(dataAccount)
    function onVaultOwnerChanged(address _oldOwner, address _newOwner) external;

    // ═══════════════════════════════════════════
    //          OPERATOR OPERATIONS
    // ═══════════════════════════════════════════

    /// @notice Add pre-registered deposit data entries for a vault with on-chain validation
    /// @dev Callable by: operator only | Checks: pubkey/signature lengths, depositDataRoot, no duplicates
    /// @param _vaultIndex The vault index to add deposit data for
    /// @param _data Array of pre-deposit data entries (pubkey, signature, depositDataRoot)
    @signer(operatorAccount)
    @mutableAccount(dataAccount)
    function addDepositData(uint64 _vaultIndex, PreDepositData[] calldata _data) external;

    /// @notice Remove unused deposit data entries from the end of the queue
    /// @dev Callable by: operator only | Checks: count <= available entries
    /// @param _vaultIndex The vault index
    /// @param _count Number of entries to remove
    @signer(operatorAccount)
    @mutableAccount(dataAccount)
    function removeDepositData(uint64 _vaultIndex, uint64 _count) external;

    // ═══════════════════════════════════════════
    //          OWNER (ADMIN) OPERATIONS
    // ═══════════════════════════════════════════

    /// @notice Set the operator address
    /// @dev Callable by: owner only | Checks: non-zero, not same as current
    /// @param _operator The new operator address
    @signer(owner)
    @mutableAccount(dataAccount)
    function setOperator(address _operator) external;

    /// @notice Set the maximum deposit data entries per addDepositData call
    /// @dev Callable by: owner only | Checks: non-zero, not same as current
    /// @param _maxCount New limit (0 = no limit)
    @signer(owner)
    @mutableAccount(dataAccount)
    function setMaxDepositDataCountPerCall(uint64 _maxCount) external;

    /// @notice Pause all deposit and topUp operations
    /// @dev Callable by: owner only | Checks: not already paused
    @signer(owner)
    @mutableAccount(dataAccount)
    function pauseDeposits() external;

    /// @notice Resume deposit and topUp operations
    /// @dev Callable by: owner only | Checks: currently paused
    @signer(owner)
    @mutableAccount(dataAccount)
    function resumeDeposits() external;

    /// @notice Recover ETH accidentally sent to the router (bypassing deposit/topUp).
    /// @dev Callable by: owner only | Checks: non-zero recipient and amount, balance sufficient, nonReentrant.
    /// @param _to Recipient address for the rescued ETH
    /// @param _amount Amount of ETH (wei) to sweep
    @signer(owner)
    @mutableAccount(dataAccount)
    @mutableAccount(to)
    function sweepETH(address _to, uint64 _amount) external;

    // ═══════════════════════════════════════════
    //                  EVENTS
    // ═══════════════════════════════════════════

    /// @notice Emitted when a new validator is activated via deposit
    event ValidatorDeposited(address user, address vault, uint64 amount, bytes pubkey);
    /// @notice Emitted when an existing validator is topped up with additional ETH
    event ValidatorTopUp(address user, address vault, bytes pubkey, uint64 amount);
    /// @notice Emitted when deposit data entries are added for a vault
    event DepositDataAdded(uint64 vaultIndex, uint64 count);
    /// @notice Emitted when deposit data entries are removed from a vault
    event DepositDataRemoved(uint64 vaultIndex, uint64 count);
    /// @notice Emitted when the operator address is changed
    event OperatorChanged(address newOperator);
    /// @notice Emitted when deposits are paused
    event DepositsPaused();
    /// @notice Emitted when deposits are resumed
    event DepositsResumed();
    /// @notice Emitted when the max deposit data per call limit is changed
    event MaxDepositDataCountPerCallChanged(uint64 newMaxCount);
    /// @notice Emitted when ETH held by the router is swept to a recipient by the owner
    event ETHSwept(address to, uint64 amount);
    /// @notice Emitted when the router migrates `userVaults` / `userVaultIndex` records
    ///         from the previous owner to the new owner after a vault ownership transfer.
    event VaultOwnerSynced(
        address vault,
        address oldOwner,
        address newOwner,
        uint64 vaultIndex
    );
}