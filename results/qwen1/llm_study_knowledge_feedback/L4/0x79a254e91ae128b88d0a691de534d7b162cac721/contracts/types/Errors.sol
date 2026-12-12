library Errors {
    function Unauthorized() internal pure { revert("Unauthorized"); }
    function ZeroAddress() internal pure { revert("ZeroAddress"); }
    function ZeroShares() internal pure { revert("ZeroShares"); }
    function ZeroAssets() internal pure { revert("ZeroAssets"); }
    function EmptyNameOrSymbol() internal pure { revert("EmptyNameOrSymbol"); }
    function NoPendingRedeem() internal pure { revert("NoPendingRedeem"); }
    function InsufficientBalance() internal pure { revert("InsufficientBalance"); }
    function InsufficientClaimable() internal pure { revert("InsufficientClaimable"); }
    function TransferInsufficient() internal pure { revert("TransferInsufficient"); }
    function InvalidRate() internal pure { revert("InvalidRate"); }
    function RateOutOfBounds() internal pure { revert("RateOutOfBounds"); }
    function InvalidFee() internal pure { revert("InvalidFee"); }
    function ERC7540SelfOperatorNotAllowed() internal pure { revert("ERC7540SelfOperatorNotAllowed"); }
    function ERC7540Expired() internal pure { revert("ERC7540Expired"); }
    function ERC7540UsedAuthorization() internal pure { revert("ERC7540UsedAuthorization"); }
    function ERC7540InvalidSigner() internal pure { revert("ERC7540InvalidSigner"); }
    function ERC7540ZeroPayout() internal pure { revert("ERC7540ZeroPayout"); }
    function ERC7540AsyncFlow() internal pure { revert("ERC7540AsyncFlow"); }
    function NestPredicateProxyPredicateUnauthorizedTransaction() internal pure { revert("NestPredicateProxyPredicateUnauthorizedTransaction"); }
    function UpperBoundTooSmall() internal pure { revert("UpperBoundTooSmall"); }
    function LowerBoundTooLarge() internal pure { revert("LowerBoundTooLarge"); }
    function ManagementFeeTooLarge() internal pure { revert("ManagementFeeTooLarge"); }
    function Paused() internal pure { revert("Paused"); }
    function ZeroFeesOwed() internal pure { revert("ZeroFeesOwed"); }
    function OnlyCallableByNestShare() internal pure { revert("OnlyCallableByNestShare"); }
    function UpdateDelayTooLarge() internal pure { revert("UpdateDelayTooLarge"); }
    function MinimumUpdateDelayNotPassed() internal pure { revert("MinimumUpdateDelayNotPassed"); }
    function UnexpectedNonZeroAmount() internal pure { revert("UnexpectedNonZeroAmount"); }
    function UnknownRedeemType() internal pure { revert("UnknownRedeemType"); }
    function ShareOFTNotNestShare(address shareOFT) internal pure { revert("ShareOFTNotNestShare"); }
    function ShareTokenNotVaultShare(address shareToken, address vault) internal pure { revert("ShareTokenNotVaultShare"); }
    function RecoverFailed() internal pure { revert("RecoverFailed"); }
    function NonZeroMsgValueLocal(uint64 msgValue) internal pure { revert("NonZeroMsgValueLocal"); }
    function PerformanceFeeTooLarge() internal pure { revert("PerformanceFeeTooLarge"); }
    function HurdleRateTooLarge() internal pure { revert("HurdleRateTooLarge"); }
    function HoldbackRateTooLarge() internal pure { revert("HoldbackRateTooLarge"); }
    function CrystallizationWindowTooLarge() internal pure { revert("CrystallizationWindowTooLarge"); }
    function EpochsPerWindowTooLarge() internal pure { revert("EpochsPerWindowTooLarge"); }
    function SameValue() internal pure { revert("SameValue"); }
    function RenounceOwnershipDisabled() internal pure { revert("RenounceOwnershipDisabled"); }
    function IncompatibleAccountant() internal pure { revert("IncompatibleAccountant"); }
    function IncompatibleOperatorRegistry() internal pure { revert("IncompatibleOperatorRegistry"); }
    function TotalSupplyBelowLocal() internal pure { revert("TotalSupplyBelowLocal"); }
    function FeeAccrualDisabled() internal pure { revert("FeeAccrualDisabled"); }
}