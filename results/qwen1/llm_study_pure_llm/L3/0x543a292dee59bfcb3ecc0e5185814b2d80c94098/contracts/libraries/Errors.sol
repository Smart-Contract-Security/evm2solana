// SPDX-License-Identifier: MIT
pragma solidity ^0.8.28;

/// @title Errors
/// @notice Centralized custom errors for Apyee contracts (gas-efficient over require strings).
/// @dev Pause-related errors come from OpenZeppelin Pausable (EnforcedPause / ExpectedPause).
library Errors {
    // --- Access ---
    error NotOwner();
    error NotKeeper();
    error NotGuardian();
    error NotVault();

    // --- Config ---
    error ZeroAddress();
    error ZeroAmount();
    error FeeTooHigh(uint64 requested, uint64 max);
    error InvalidAllocation(uint64 totalBps);

    // --- Vault ---
    error DepositCapReached(uint64 requested, uint64 cap);
    error UserCapExceeded(uint64 cap, uint64 attempted);
    error WithdrawalExceedsBalance(uint64 requested, uint64 available);
    error IdleInsufficient(uint64 requested, uint64 available);

    // --- Strategy ---
    error StrategyNotWhitelisted(address strategy);
    error StrategyAlreadyAdded(address strategy);
    error StrategyHasBalance(address strategy, uint64 balance);
    error StrategyBlacklisted(address strategy);
    error BlacklistCooldownActive(uint64 remaining);
    error AssetMismatch(address expected, address actual);
    error ProtocolCallFailed(uint64 errorCode);

    // --- Allocation ---
    error AllocationExceeded(uint64 requested, uint64 max);
}