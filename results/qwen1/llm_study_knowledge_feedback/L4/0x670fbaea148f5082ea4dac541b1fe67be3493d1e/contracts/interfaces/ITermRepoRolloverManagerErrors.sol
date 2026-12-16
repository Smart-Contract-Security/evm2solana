//SPDX-License-Identifier: CC-BY-NC-ND-4.0

/// @notice ITermRepoRolloverManagerErrors defines all errors emitted by TermRepoRolloverManager.
interface ITermRepoRolloverManagerErrors {
    function AlreadyTermContractPaired() external;
    function AuctionEndsAfterRepayment() external;
    function AuctionEndsBeforeMaturity() external;
    function BorrowerRepurchaseObligationInsufficient() external;
    function CollateralTokenNotSupported(address invalidCollateralToken) external;
    function DifferentPurchaseToken(
        address currentPurchaseToken,
        address rolloverPurchaseToken
    ) external;
    function EndOfRepurchaseWindowReached() external;
    function InvalidParameters(string calldata reason) external;
    function NoRolloverToCancel() external;
    function NotTermContract(address invalidAddress) external;
    function RepurchaseWindowOver() external;
    function RolloverAddressNotApproved(address invalidAddress) external;
    function RolloverLockedToAuction() external;
    function RolloverProcessedToTerm() external;
    function ZeroBorrowerRepurchaseObligation() external;
}