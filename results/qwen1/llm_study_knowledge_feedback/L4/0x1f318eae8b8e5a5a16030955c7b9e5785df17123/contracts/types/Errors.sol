library Errors {
    function Unauthorized() internal pure { revert(); }
    function ZeroAddress() internal pure { revert(); }
    function ZeroShares() internal pure { revert(); }
    function ZeroAssets() internal pure { revert(); }
    function EmptyNameOrSymbol() internal pure { revert(); }
    function NoPendingRedeem() internal pure { revert(); }
    function InsufficientBalance() internal pure { revert(); }
    function InsufficientClaimable() internal pure { revert(); }
    function TransferInsufficient() internal pure { revert(); }
    function InvalidRate() internal pure { revert(); }
    function RateOutOfBounds() internal pure { revert(); }
    function InvalidFee() internal pure { revert(); }
    function ERC7540SelfOperatorNotAllowed() internal pure { revert(); }
    function ERC7540Expired() internal pure { revert(); }
    function ERC7540UsedAuthorization() internal pure { revert(); }
    function ERC7540InvalidSigner() internal pure { revert(); }
    function ERC7540ZeroPayout() internal pure { revert(); }
    function ERC7540AsyncFlow() internal pure { revert(); }
    function NestPredicateProxyPredicateUnauthorizedTransaction() internal pure { revert(); }
    function UpperBoundTooSmall() internal pure { revert(); }
    function LowerBoundTooLarge() internal pure { revert(); }
    function ManagementFeeTooLarge() internal pure { revert(); }
    function Paused() internal pure { revert(); }
    function ZeroFeesOwed() internal pure { revert(); }
    function OnlyCallableByNestShare() internal pure { revert(); }
    function UpdateDelayTooLarge() internal pure { revert(); }
    function MinimumUpdateDelayNotPassed() internal pure { revert(); }
    function UnexpectedNonZeroAmount() internal pure { revert(); }
    function UnknownRedeemType() internal pure { revert(); }
    function ShareOFTNotNestShare(address shareOFT) internal pure { revert(); }
    function ShareTokenNotVaultShare(address shareToken, address vault) internal pure { revert(); }
    function RecoverFailed() internal pure { revert(); }
    function NonZeroMsgValueLocal(uint64 msgValue) internal pure { revert(); }
    function PerformanceFeeTooLarge() internal pure { revert(); }
    function HurdleRateTooLarge() internal pure { revert(); }
    function HoldbackRateTooLarge() internal pure { revert(); }
    function CrystallizationWindowTooLarge() internal pure { revert(); }
    function EpochsPerWindowTooLarge() internal pure { revert(); }
    function SameValue() internal pure { revert(); }
    function RenounceOwnershipDisabled() internal pure { revert(); }
    function IncompatibleAccountant() internal pure { revert(); }
    function IncompatibleOperatorRegistry() internal pure { revert(); }
    function TotalSupplyBelowLocal() internal pure { revert(); }
    function FeeAccrualDisabled() internal pure { revert(); }
}