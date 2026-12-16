library Errors {
    // --- Access ---
    function NotOwner() internal pure { revert(); }
    function NotKeeper() internal pure { revert(); }
    function NotGuardian() internal pure { revert(); }
    function NotVault() internal pure { revert(); }

    // --- Config ---
    function ZeroAddress() internal pure { revert(); }
    function ZeroAmount() internal pure { revert(); }
    function FeeTooHigh(uint64 requested, uint64 max) internal pure { revert(); }
    function InvalidAllocation(uint64 totalBps) internal pure { revert(); }

    // --- Vault ---
    function DepositCapReached(uint64 requested, uint64 cap) internal pure { revert(); }
    function UserCapExceeded(uint64 cap, uint64 attempted) internal pure { revert(); }
    function WithdrawalExceedsBalance(uint64 requested, uint64 available) internal pure { revert(); }
    function IdleInsufficient(uint64 requested, uint64 available) internal pure { revert(); }

    // --- Strategy ---
    function StrategyNotWhitelisted(address strategy) internal pure { revert(); }
    function StrategyAlreadyAdded(address strategy) internal pure { revert(); }
    function StrategyHasBalance(address strategy, uint64 balance) internal pure { revert(); }
    function StrategyBlacklisted(address strategy) internal pure { revert(); }
    function BlacklistCooldownActive(uint64 remaining) internal pure { revert(); }
    function AssetMismatch(address expected, address actual) internal pure { revert(); }
    function ProtocolCallFailed(uint64 errorCode) internal pure { revert(); }

    // --- Allocation ---
    function AllocationExceeded(uint64 requested, uint64 max) internal pure { revert(); }
}