// SPDX-License-Identifier: GPL-3.0

/// @title ErrorsLib - Consolidated error definitions for the EAG Staking Protocol
/// @notice All custom errors used across EAG staking contracts are defined here in a
///         single library to ensure consistent ABI selectors and avoid duplication.
library ErrorsLib {
    // ═══════════════════════════════════════════
    //            SHARED / GENERIC
    // ═══════════════════════════════════════════

    /// @notice A required argument is zero (address(0), 0, or empty bytes)
    function ZeroArgument(string memory name) internal pure {
        revert("ZeroArgument");
    }
    /// @notice A setter is called with the same value already stored
    function RepeatedArgument() internal pure {
        revert("RepeatedArgument");
    }
    /// @notice Caller is not authorized for the requested operation
    function SenderNotAuthorized() internal pure {
        revert("SenderNotAuthorized");
    }
    /// @notice Two paired arrays have different lengths
    function MismatchedArrayLengths(uint64 expected, uint64 actual) internal pure {
        revert("MismatchedArrayLengths");
    }
    /// @notice An ETH transfer via low-level call fails
    function TransferFailed(address recipient, uint64 amount) internal pure {
        revert("TransferFailed");
    }

    // ═══════════════════════════════════════════
    //            RATE / FEE
    // ═══════════════════════════════════════════

    /// @notice Combined service + contribution fee rates exceed 100 % (10 000 bps)
    function InvalidRate(address vault, uint64 serviceRate, uint64 contributionRate) internal pure {
        revert("InvalidRate");
    }

    // ═══════════════════════════════════════════
    //           STAKING ROUTER
    // ═══════════════════════════════════════════

    /// @notice Caller is not the operator
    function SenderNotOperator() internal pure {
        revert("SenderNotOperator");
    }
    /// @notice Deposit below the 32 ETH minimum
    function DepositBelowMinimum() internal pure {
        revert("DepositBelowMinimum");
    }
    /// @notice Deposit above the 2048 ETH maximum
    function DepositAboveMaximum() internal pure {
        revert("DepositAboveMaximum");
    }
    /// @notice Amount is not aligned to 1 Gwei
    function AmountNotGweiAligned() internal pure {
        revert("AmountNotGweiAligned");
    }
    /// @notice No pre-registered deposit data available for the vault
    function InsufficientDepositData() internal pure {
        revert("InsufficientDepositData");
    }
    /// @notice User has no vault assigned (required for topup)
    function NoVaultAssigned() internal pure {
        revert("NoVaultAssigned");
    }
    /// @notice Contract is already paused
    function DepositsAlreadyPaused() internal pure {
        revert("DepositsAlreadyPaused");
    }
    /// @notice Contract is already active
    function DepositsAlreadyResumed() internal pure {
        revert("DepositsAlreadyResumed");
    }
    /// @notice Deposit count change does not match expected number
    function DepositCountMismatch() internal pure {
        revert("DepositCountMismatch");
    }
    /// @notice Pubkey already registered across any vault
    function DuplicatePubkey() internal pure {
        revert("DuplicatePubkey");
    }
    /// @notice Vault index exceeds the allowed lookahead range
    function VaultIndexOutOfRange() internal pure {
        revert("VaultIndexOutOfRange");
    }
    /// @notice Provided depositDataRoot does not match the recomputed value
    function InvalidDepositDataRoot() internal pure {
        revert("InvalidDepositDataRoot");
    }
    /// @notice Batch size exceeds the per-call limit
    function ExceedsMaxDepositDataPerCall() internal pure {
        revert("ExceedsMaxDepositDataPerCall");
    }
    /// @notice msg.value must be exactly 32 ETH or >= 33 ETH (activation + >=1 ETH topup)
    ///         and must not exceed MAX_DEPOSIT_AMOUNT
    function InvalidDepositAmount(uint64 value) internal pure {
        revert("InvalidDepositAmount");
    }
    /// @notice Caller is not a real vault deployed by the EAGVaultFactory
    function SenderNotRealVault() internal pure {
        revert("SenderNotRealVault");
    }
    /// @notice The vault recorded under the old owner does not match the calling vault
    function VaultOwnerMismatch() internal pure {
        revert("VaultOwnerMismatch");
    }
    /// @notice The new owner already has a vault assigned in the router
    function NewOwnerAlreadyHasVault() internal pure {
        revert("NewOwnerAlreadyHasVault");
    }

    // ═══════════════════════════════════════════
    //            VALIDATOR
    // ═══════════════════════════════════════════

    /// @notice BLS public key is not exactly 48 bytes
    function InvalidPubkeyLength() internal pure {
        revert("InvalidPubkeyLength");
    }
    /// @notice BLS signature is not exactly 96 bytes
    function InvalidSignatureLength() internal pure {
        revert("InvalidSignatureLength");
    }
    /// @notice Validator is not in the expected status for the operation
    function ValidatorStatusError() internal pure {
        revert("ValidatorStatusError");
    }

    // ═══════════════════════════════════════════
    //          WITHDRAW VAULT
    // ═══════════════════════════════════════════

    /// @notice initialize() called more than once
    function AlreadyInitialized() internal pure {
        revert("AlreadyInitialized");
    }
    /// @notice Caller is not the vault owner
    function SenderNotOwner() internal pure {
        revert("SenderNotOwner");
    }
    /// @notice Caller is not the pending owner
    function SenderNotPendingOwner() internal pure {
        revert("SenderNotPendingOwner");
    }
    /// @notice Caller is not the EAGVaultFactory
    function SenderNotEAGVaultFactory() internal pure {
        revert("SenderNotEAGVaultFactory");
    }
    /// @notice Caller is not the EAGVaultOperator
    function SenderNotEAGVaultOperator() internal pure {
        revert("SenderNotEAGVaultOperator");
    }
    /// @notice msg.value less than the required EIP-7002 withdrawal fee
    function InsufficientValidatorWithdrawalFee(uint64 passed, uint64 required_) internal pure {
        revert("InsufficientValidatorWithdrawalFee");
    }
    /// @notice Attempting to collect native ETH via collectERC20
    function EthCollectionNotAllowed() internal pure {
        revert("EthCollectionNotAllowed");
    }
    /// @notice renounceOwnership is disabled by design
    function RenouncementNotAllowed() internal pure {
        revert("RenouncementNotAllowed");
    }
    /// @notice EAGVaultOperator has not been set
    function EAGVaultOperatorNotInitialized() internal pure {
        revert("EAGVaultOperatorNotInitialized");
    }
    /// @notice Vault balance insufficient to cover total fees during claimAll
    function InsufficientClaimableBalance(uint64 totalAmountInVault, uint64 totalFees) internal pure {
        revert("InsufficientClaimableBalance");
    }
    /// @notice Vault balance insufficient to cover the amount
    function InsufficientBalance(uint64 balance, uint64 amount) internal pure {
        revert("InsufficientBalance");
    }

    // ═══════════════════════════════════════════
    //          VAULT OPERATOR
    // ═══════════════════════════════════════════

    /// @notice Caller is not the oracle
    function SenderNotOracle() internal pure {
        revert("SenderNotOracle");
    }
    /// @notice Caller is not the StakingRouter
    function SenderNotStakingRouter() internal pure {
        revert("SenderNotStakingRouter");
    }
    /// @notice Caller is not the Fee operator
    function SenderNotFeeOperator() internal pure {
        revert("SenderNotFeeOperator");
    }
    /// @notice Caller is not the VaultFactory
    function SenderNotVaultFactory() internal pure {
        revert("SenderNotVaultFactory");
    }
    /// @notice Validator pubkey already registered globally across all vaults.
    function ValidatorAlreadyRegisteredGlobally(bytes32 pubkeyHash) internal pure {
        revert("ValidatorAlreadyRegisteredGlobally");
    }
    /// @notice Batch exceeds maximum allowed size
    function BatchTooLarge() internal pure {
        revert("BatchTooLarge");
    }
    /// @notice Vault address is not a real vault deployed by the EAGVaultFactory
    function InvalidVault(address vault) internal pure {
        revert("InvalidVault");
    }
    /// @notice Vault array is not strictly ascending by address
    function VaultsNotSorted(address vault) internal pure {
        revert("VaultsNotSorted");
    }
    /// @notice Duplicate vault address found within the same batch input
    function DuplicatedVault(address vault) internal pure {
        revert("DuplicatedVault");
    }
    /// @notice Vault has already been initialized
    function VaultAlreadyInitialized() internal pure {
        revert("VaultAlreadyInitialized");
    }
    /// @notice Report timestamp is not newer than the stored one
    function StaleReport(address vault) internal pure {
        revert("StaleReport");
    }
    /// @notice Report timestamp is in the future
    function FutureTimestamp(address vault) internal pure {
        revert("FutureTimestamp");
    }
    /// @notice Vault has not been initialized
    function VaultNotInitialized(address vault) internal pure {
        revert("VaultNotInitialized");
    }
    /// @notice Reported amount exceeds the vault balance
    function ReportedAmountExceedsVaultBalance(address vault, uint64 reportedAmount, uint64 reservedBalance, uint64 vaultBalance) internal pure {
        revert("ReportedAmountExceedsVaultBalance");
    }

    // ═══════════════════════════════════════════
    //          VAULT FACTORY
    // ═══════════════════════════════════════════

    /// @notice Caller is not the authorized deployer
    function SenderNotAuthorizedDeployer() internal pure {
        revert("SenderNotAuthorizedDeployer");
    }
    /// @notice Caller is not the admin
    function SenderNotAdmin() internal pure {
        revert("SenderNotAdmin");
    }
    /// @notice Predicted vault address already has deployed code
    function AddressAlreadyDeployed(address target) internal pure {
        revert("AddressAlreadyDeployed");
    }
}