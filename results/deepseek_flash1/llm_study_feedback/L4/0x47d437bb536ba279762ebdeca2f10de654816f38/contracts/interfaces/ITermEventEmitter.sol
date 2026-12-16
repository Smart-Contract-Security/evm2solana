//SPDX-License-Identifier: CC-BY-NC-ND-4.0
pragma solidity ^0.8.22;

interface ITermAuctionEvents {
    event TermAuctionInitialized(
        bytes32 indexed termRepoId,
        bytes32 indexed termAuctionId,
        address indexed termAuction,
        uint256 auctionEndTime,
        address deployerWallet,
        string version
    );
    event BidAssigned(bytes32 indexed termAuctionId, bytes32 indexed id, uint256 amount);
    event OfferAssigned(bytes32 indexed termAuctionId, bytes32 indexed id, uint256 amount);
    event AuctionCompleted(
        bytes32 indexed termAuctionId,
        uint256 timestamp,
        uint256 blockNumber,
        uint256 totalAssignedBids,
        uint256 totalAssignedOffers,
        uint256 clearingPrice
    );
    event AuctionCancelled(bytes32 indexed termAuctionId, bool nonViableAuction, bool auctionCancelledforWithdrawal);
    event CompleteAuctionPaused(bytes32 indexed termAuctionId, bytes32 indexed termRepoId);
    event CompleteAuctionUnpaused(bytes32 indexed termAuctionId, bytes32 indexed termRepoId);
}

interface ITermAuctionBidLockerEvents {
    event TermAuctionBidLockerInitialized(
        bytes32 indexed termRepoId,
        bytes32 indexed termAuctionId,
        address indexed termAuctionBidLocker,
        uint256 auctionStartTime,
        uint256 revealTime,
        uint256 maxBidPrice,
        uint256 minimumTenderAmount,
        uint256 dayCountFractionMantissa
    );
    event BidLocked(bytes32 indexed termAuctionId, bytes32 indexed id, address indexed bidder, uint256 bidPrice, uint256 amount, address purchaseToken, address referralAddress);
    event BidRevealed(bytes32 indexed termAuctionId, bytes32 indexed id, uint256 bidPrice);
    event BidUnlocked(bytes32 indexed termAuctionId, bytes32 indexed id);
    event BidInShortfall(bytes32 indexed termAuctionId, bytes32 indexed id);
    event BidLockingPaused(bytes32 indexed termAuctionId, bytes32 indexed termRepoId);
    event BidLockingUnpaused(bytes32 indexed termAuctionId, bytes32 indexed termRepoId);
    event BidUnlockingPaused(bytes32 indexed termAuctionId, bytes32 indexed termRepoId);
    event BidUnlockingUnpaused(bytes32 indexed termAuctionId, bytes32 indexed termRepoId);
}

interface ITermAuctionOfferLockerEvents {
    event TermAuctionOfferLockerInitialized(
        bytes32 indexed termRepoId,
        bytes32 indexed termAuctionId,
        address indexed termAuctionOfferLocker,
        uint256 auctionStartTime,
        uint256 revealTime,
        uint256 maxOfferPrice,
        uint256 minimumTenderAmount
    );
    event OfferLocked(bytes32 indexed termAuctionId, bytes32 indexed id, address indexed offeror, bytes32 offerPrice, uint256 amount, address purchaseToken, address referralAddress);
    event OfferRevealed(bytes32 indexed termAuctionId, bytes32 indexed id, uint256 offerPrice);
    event OfferUnlocked(bytes32 indexed termAuctionId, bytes32 indexed id);
    event OfferLockingPaused(bytes32 indexed termAuctionId, bytes32 indexed termRepoId);
    event OfferLockingUnpaused(bytes32 indexed termAuctionId, bytes32 indexed termRepoId);
    event OfferUnlockingPaused(bytes32 indexed termAuctionId, bytes32 indexed termRepoId);
    event OfferUnlockingUnpaused(bytes32 indexed termAuctionId, bytes32 indexed termRepoId);
}

interface ITermRepoCollateralManagerEvents {
    event TermRepoCollateralManagerInitialized(
        bytes32 indexed termRepoId,
        address indexed termRepoCollateralManager,
        address[] collateralTokens,
        uint256[] initialCollateralRatios,
        uint256[] maintenanceCollateralRatios,
        uint256[] liquidatedDamagesSchedule
    );
    event PairReopeningBidLocker(bytes32 indexed termRepoId, address indexed termRepoCollateralManager, address indexed termAuctionBidLocker);
    event CollateralLocked(bytes32 indexed termRepoId, address indexed borrower, address indexed collateralToken, uint256 amount);
    event CollateralUnlocked(bytes32 indexed termRepoId, address indexed borrower, address indexed collateralToken, uint256 amount);
    event Liquidation(
        bytes32 indexed termRepoId,
        address indexed borrower,
        address indexed liquidator,
        uint256 closureAmount,
        address collateralToken,
        uint256 amountLiquidated,
        uint256 protocolSeizureAmount,
        bool defaultLiquidation
    );
    event LiquidationPaused(bytes32 indexed termRepoId);
    event LiquidationUnpaused(bytes32 indexed termRepoId);
}

interface ITermRepoServicerEvents {
    event TermRepoServicerInitialized(
        bytes32 indexed termRepoId,
        address indexed termRepoServicer,
        address purchaseToken,
        uint256 maturityTimestamp,
        uint256 endOfRepurchaseWindow,
        uint256 redemptionTimestamp,
        uint256 servicingFee,
        address deployerWallet,
        string version
    );
    event ReopeningOfferLockerPaired(bytes32 indexed termRepoId, address indexed termRepoServicer, address indexed termAuctionOfferLocker, address termAuction);
    event OfferLockedByServicer(bytes32 indexed termRepoId, address indexed offeror, uint256 amount);
    event OfferUnlockedByServicer(bytes32 indexed termRepoId, address indexed offeror, uint256 amount);
    event OfferFulfilled(bytes32 indexed offerId, address indexed offeror, uint256 purchasePrice, uint256 repurchasePrice, uint256 repoTokensMinted);
    event TermRepoTokensRedeemed(bytes32 indexed termRepoId, address indexed redeemer, uint256 redemptionAmount, uint256 redemptionHaircut);
    event BidFulfilled(bytes32 indexed termRepoId, address indexed bidder, uint256 purchasePrice, uint256 repurchasePrice, uint256 servicingFees);
    event ExposureOpenedOnRolloverNew(bytes32 indexed termRepoId, address indexed borrower, uint256 purchasePrice, uint256 repurchasePrice, uint256 servicingFees);
    event ExposureClosedOnRolloverExisting(bytes32 indexed termRepoId, address indexed borrower, uint256 amountRolled);
    event RepurchasePaymentSubmitted(bytes32 indexed termRepoId, address indexed borrower, uint256 amount);
    event MintExposureAccessGranted(bytes32 indexed termRepoId, address indexed authedUser);
    event MintExposure(bytes32 indexed termRepoId, address indexed minter, uint256 netTokensReceived, uint256 servicingFeeTokens, uint256 repurchasePrice);
    event BurnCollapseExposure(bytes32 indexed termRepoId, address indexed borrower, uint256 closeAmount);
}

interface ITermRepoRolloverManagerEvents {
    event TermRepoRolloverManagerInitialized(bytes32 indexed termRepoId, address indexed rolloverManager);
    event RolloverTermApproved(bytes32 indexed termRepoId, bytes32 indexed rolloverTermAuctionId);
    event RolloverTermApprovalRevoked(bytes32 indexed termRepoId, bytes32 indexed rolloverTermAuctionId);
    event RolloverElection(bytes32 indexed termRepoId, bytes32 indexed rolloverTermRepoId, address indexed borrower, address rolloverAuction, uint256 rolloverAmount, bytes32 hashedBidPrice);
    event RolloverCancellation(bytes32 indexed termRepoId, address indexed borrower);
    event RolloverProcessed(bytes32 indexed termRepoId, address indexed borrower);
}

interface ITermRepoLockerEvents {
    event TermRepoLockerInitialized(bytes32 indexed termRepoId, address indexed termRepoLocker);
    event TermRepoLockerTransfersPaused(bytes32 indexed termRepoId);
    event TermRepoLockerTransfersUnpaused(bytes32 indexed termRepoId);
}

interface ITermRepoTokenEvents {
    event TermRepoTokenInitialized(bytes32 indexed termRepoId, address indexed termRepoToken, uint256 redemptionRatio);
    event TermRepoTokenMintingPaused(bytes32 indexed termRepoId);
    event TermRepoTokenMintingUnpaused(bytes32 indexed termRepoId);
    event TermRepoTokenBurningPaused(bytes32 indexed termRepoId);
    event TermRepoTokenBurningUnpaused(bytes32 indexed termRepoId);
}

interface ITermIntentEvents {
    event IntentFilled(
        bytes32 indexed orderHash,
        bytes32 indexed termRepoId,
        address purchaseToken,
        address maker,
        address taker,
        address makerToken,
        address takerToken,
        uint256 offerRate,
        uint256 makerTokenAmountFilled,
        uint256 takerTokenAmountFilled,
        uint256 proratedBorrowFee,
        address feeRecipient,
        uint256 originalOrderAmount,
        uint256 expiry,
        uint256 salt
    );
    event IntentCancelled(bytes32 indexed orderHash);
    event RepoTokenSwapFilled(bytes32 indexed orderHash, bytes32 indexed termRepoId, address maker, address taker, address makerToken, address takerToken, uint256 offerRate, uint256 makerTokenAmountFilled, uint256 takerTokenAmountFilled, uint256 proratedBorrowFee, address feeRecipient, uint256 originalOrderAmount, uint256 expiry, uint256 salt);
    event LimitOrderTokenPairMinSaltValue(address indexed maker, address indexed makerToken, address indexed takerToken, uint256 minSaltValue);
    event SwapOrderTokenPairMinSaltValue(address indexed maker, address indexed makerToken, address indexed takerToken, uint256 minSaltValue);
}

interface ITermEventEmitterEvents {
    event DelistTermRepo(bytes32 indexed termRepoId);
    event DelistTermAuction(bytes32 indexed termAuctionId);
    event TermContractUpgraded(address indexed proxy, address indexed implementation);
}

struct TermAuctionBid {
    bytes32 id;
    address bidder;
    uint256 bidPrice;
    uint256 amount;
    address purchaseToken;
}

struct RepoTokenSwapData {
    bytes32 orderHash;
    bytes32 termRepoId;
    address maker;
    address taker;
    address makerToken;
    address takerToken;
    uint256 offerRate;
    uint256 makerTokenAmountFilled;
    uint256 takerTokenAmountFilled;
    uint256 proratedBorrowFee;
    address feeRecipient;
    uint256 originalOrderAmount;
    uint256 expiry;
    uint256 salt;
}

interface ITermEventEmitter is
    ITermAuctionEvents,
    ITermAuctionBidLockerEvents,
    ITermAuctionOfferLockerEvents,
    ITermRepoCollateralManagerEvents,
    ITermRepoServicerEvents,
    ITermRepoRolloverManagerEvents,
    ITermRepoLockerEvents,
    ITermRepoTokenEvents,
    ITermIntentEvents,
    ITermEventEmitterEvents
{
    function pairTermContract(address termContract) external;

    function emitTermAuctionInitialized(
        bytes32 termRepoId,
        bytes32 termAuctionId,
        address termAuction,
        uint256 auctionEndTime,
        address deployerWallet,
        string calldata version
    ) external;

    function emitBidAssigned(
        bytes32 termAuctionId,
        bytes32 id,
        uint256 amount
    ) external;

    function emitOfferAssigned(
        bytes32 termAuctionId,
        bytes32 id,
        uint256 amount
    ) external;

    function emitAuctionCompleted(
        bytes32 termAuctionId,
        uint256 timestamp,
        uint256 blockNumber,
        uint256 totalAssignedBids,
        uint256 totalAssignedOffers,
        uint256 clearingPrice
    ) external;

    function emitAuctionCancelled(
        bytes32 termAuctionId,
        bool nonViableAuction,
        bool auctionCancelledforWithdrawal
    ) external;

    function emitCompleteAuctionPaused(
        bytes32 termAuctionId,
        bytes32 termRepoId
    ) external;

    function emitCompleteAuctionUnpaused(
        bytes32 termAuctionId,
        bytes32 termRepoId
    ) external;

    function emitTermAuctionBidLockerInitialized(
        bytes32 termRepoId,
        bytes32 termAuctionId,
        address termAuctionBidLocker,
        uint256 auctionStartTime,
        uint256 revealTime,
        uint256 maxBidPrice,
        uint256 minimumTenderAmount,
        uint256 dayCountFractionMantissa
    ) external;

    function emitBidLocked(
        bytes32 termAuctionId,
        TermAuctionBid calldata bid,
        address referralAddress
    ) external;

    function emitBidRevealed(
        bytes32 termAuctionId,
        bytes32 id,
        uint256 bidPrice
    ) external;

    function emitBidUnlocked(bytes32 termAuctionId, bytes32 id) external;

    function emitBidInShortfall(bytes32 termAuctionId, bytes32 id) external;

    function emitBidLockingPaused(
        bytes32 termAuctionId,
        bytes32 termRepoId
    ) external;

    function emitBidLockingUnpaused(
        bytes32 termAuctionId,
        bytes32 termRepoId
    ) external;

    function emitBidUnlockingPaused(
        bytes32 termAuctionId,
        bytes32 termRepoId
    ) external;

    function emitBidUnlockingUnpaused(
        bytes32 termAuctionId,
        bytes32 termRepoId
    ) external;

    function emitTermAuctionOfferLockerInitialized(
        bytes32 termRepoId,
        bytes32 termAuctionId,
        address termAuctionOfferLocker,
        uint256 auctionStartTime,
        uint256 revealTime,
        uint256 maxOfferPrice,
        uint256 minimumTenderAmount
    ) external;

    function emitOfferLocked(
        bytes32 termAuctionId,
        bytes32 id,
        address offeror,
        bytes32 offerPrice,
        uint256 amount,
        address purchaseToken,
        address referralAddress
    ) external;

    function emitOfferRevealed(
        bytes32 termAuctionId,
        bytes32 id,
        uint256 offerPrice
    ) external;

    function emitOfferUnlocked(bytes32 termAuctionId, bytes32 id) external;

    function emitOfferLockingPaused(
        bytes32 termAuctionId,
        bytes32 termRepoId
    ) external;

    function emitOfferLockingUnpaused(
        bytes32 termAuctionId,
        bytes32 termRepoId
    ) external;

    function emitOfferUnlockingPaused(
        bytes32 termAuctionId,
        bytes32 termRepoId
    ) external;

    function emitOfferUnlockingUnpaused(
        bytes32 termAuctionId,
        bytes32 termRepoId
    ) external;

    function emitTermRepoCollateralManagerInitialized(
        bytes32 termRepoId,
        address termRepoCollateralManager,
        address[] calldata collateralTokens,
        uint256[] calldata initialCollateralRatios,
        uint256[] calldata maintenanceCollateralRatios,
        uint256[] calldata liquidatedDamagesSchedule
    ) external;

    function emitPairReopeningBidLocker(
        bytes32 termRepoId,
        address termRepoCollateralManager,
        address termAuctionBidLocker
    ) external;

    function emitCollateralLocked(
        bytes32 termRepoId,
        address borrower,
        address collateralToken,
        uint256 amount
    ) external;

    function emitCollateralUnlocked(
        bytes32 termRepoId,
        address borrower,
        address collateralToken,
        uint256 amount
    ) external;

    function emitLiquidation(
        bytes32 termRepoId,
        address borrower,
        address liquidator,
        uint256 closureAmount,
        address collateralToken,
        uint256 amountLiquidated,
        uint256 protocolSeizureAmount,
        bool defaultLiquidation
    ) external;

    function emitLiquidationPaused(bytes32 termRepoId) external;

    function emitLiquidationUnpaused(bytes32 termRepoId) external;

    function emitTermRepoServicerInitialized(
        bytes32 termRepoId,
        address termRepoServicer,
        address purchaseToken,
        uint256 maturityTimestamp,
        uint256 endOfRepurchaseWindow,
        uint256 redemptionTimestamp,
        uint256 servicingFee,
        address deployerWallet,
        string calldata version
    ) external;

    function emitReopeningOfferLockerPaired(
        bytes32 termRepoId,
        address termRepoServicer,
        address termAuctionOfferLocker,
        address termAuction
    ) external;

    function emitOfferLockedByServicer(
        bytes32 termRepoId,
        address offeror,
        uint256 amount
    ) external;

    function emitOfferUnlockedByServicer(
        bytes32 termRepoId,
        address offeror,
        uint256 amount
    ) external;

    function emitOfferFulfilled(
        bytes32 offerId,
        address offeror,
        uint256 purchasePrice,
        uint256 repurchasePrice,
        uint256 repoTokensMinted
    ) external;

    function emitTermRepoTokensRedeemed(
        bytes32 termRepoId,
        address redeemer,
        uint256 redemptionAmount,
        uint256 redemptionHaircut
    ) external;

    function emitBidFulfilled(
        bytes32 termRepoId,
        address bidder,
        uint256 purchasePrice,
        uint256 repurchasePrice,
        uint256 servicingFees
    ) external;

    function emitExposureOpenedOnRolloverNew(
        bytes32 termRepoId,
        address borrower,
        uint256 purchasePrice,
        uint256 repurchasePrice,
        uint256 servicingFees
    ) external;

    function emitExposureClosedOnRolloverExisting(
        bytes32 termRepoId,
        address borrower,
        uint256 amountRolled
    ) external;

    function emitRepurchasePaymentSubmitted(
        bytes32 termRepoId,
        address borrower,
        uint256 amount
    ) external;

    function emitMintExposureAccessGranted(
        bytes32 termRepoId,
        address authedUser
    ) external;

    function emitMintExposure(
        bytes32 termRepoId,
        address minter,
        uint256 netTokensReceived,
        uint256 servicingFeeTokens,
        uint256 repurchasePrice
    ) external;

    function emitBurnCollapseExposure(
        bytes32 termRepoId,
        address borrower,
        uint256 closeAmount
    ) external;

    function emitTermRepoRolloverManagerInitialized(
        bytes32 termRepoId,
        address rolloverManager
    ) external;

    function emitRolloverTermApproved(
        bytes32 termRepoId,
        bytes32 rolloverTermAuctionId
    ) external;

    function emitRolloverTermApprovalRevoked(
        bytes32 termRepoId,
        bytes32 rolloverTermAuctionId
    ) external;

    function emitRolloverElection(
        bytes32 termRepoId,
        bytes32 rolloverTermRepoId,
        address borrower,
        address rolloverAuction,
        uint256 rolloverAmount,
        bytes32 hashedBidPrice
    ) external;

    function emitRolloverCancellation(
        bytes32 termRepoId,
        address borrower
    ) external;

    function emitRolloverProcessed(
        bytes32 termRepoId,
        address borrower
    ) external;

    function emitTermRepoLockerInitialized(
        bytes32 termRepoId,
        address termRepoLocker
    ) external;

    function emitTermRepoLockerTransfersPaused(bytes32 termRepoId) external;

    function emitTermRepoLockerTransfersUnpaused(bytes32 termRepoId) external;

    function emitTermRepoTokenInitialized(
        bytes32 termRepoId,
        address termRepoToken,
        uint256 redemptionRatio
    ) external;

    function emitTermRepoTokenMintingPaused(bytes32 termRepoId) external;

    function emitTermRepoTokenMintingUnpaused(bytes32 termRepoId) external;

    function emitTermRepoTokenBurningPaused(bytes32 termRepoId) external;

    function emitTermRepoTokenBurningUnpaused(bytes32 termRepoId) external;

    function emitIntentFilled(
        bytes32 orderHash,
        bytes32 termRepoId,
        address purchaseToken,
        address maker,
        address taker,
        address makerToken,
        address takerToken,
        uint256 offerRate,
        uint256 makerTokenAmountFilled,
        uint256 takerTokenAmountFilled,
        uint256 proratedBorrowFee,
        address feeRecipient,
        uint256 originalOrderAmount,
        uint256 expiry,
        uint256 salt
    ) external;

    function emitIntentCancelled(bytes32 orderHash) external;

    function emitRepoTokenSwapFilled(
        bytes32 orderHash,
        RepoTokenSwapData calldata swapData
    ) external;

    function emitLimitOrderTokenPairMinSaltValue(
        address maker,
        address makerToken,
        address takerToken,
        uint256 minSaltValue
    ) external;

    function emitSwapOrderTokenPairMinSaltValue(
        address maker,
        address makerToken,
        address takerToken,
        uint256 minSaltValue
    ) external;

    function emitDelistTermRepo(bytes32 termRepoId) external;

    function emitDelistTermAuction(bytes32 termAuctionId) external;

    function emitTermContractUpgraded(
        address proxy,
        address implementation
    ) external;
}