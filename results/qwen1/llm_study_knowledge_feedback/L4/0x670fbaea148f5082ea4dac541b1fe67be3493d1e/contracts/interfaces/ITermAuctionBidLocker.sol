struct TermAuctionBid {
    bytes32 id;
    address bidder;
    uint64 bidAmount;
    uint64 price;
    uint64 nonce;
}

struct TermAuctionBidSubmission {
    address bidder;
    uint64 bidAmount;
    uint64 priceHash;
    address[] collateralTokens;
    uint64[] collateralAmounts;
}

struct TermAuctionRevealedBid {
    bytes32 id;
    address bidder;
    uint64 bidAmount;
    uint64 price;
    uint64 nonce;
}

interface ITermAuctionBidLocker {
    function termRepoId() external view returns (bytes32);

    function termAuctionId() external view returns (bytes32);

    function auctionEndTime() external view returns (uint64);

    function dayCountFractionMantissa() external view returns (uint64);

    function purchaseToken() external view returns (address);

    function collateralTokens(
        address token
    ) external view returns (bool);

    function termAuction() external view returns (address);

    function termRepoServicer() external view returns (address);

    function lockRolloverBid(TermAuctionBid calldata bid) external;

    function lockBids(
        TermAuctionBidSubmission[] calldata bidSubmissions
    ) external returns (bytes32[] memory);

    function lockBidsWithReferral(
        TermAuctionBidSubmission[] calldata bidSubmissions,
        address referralAddress
    ) external returns (bytes32[] memory);

    function lockBidsWithReferral(
        address bidder,
        TermAuctionBidSubmission[] calldata bidSubmissions,
        address referralAddress
    ) external returns (bytes32[] memory);

    function lockedBid(
        bytes32 id
    ) external view returns (TermAuctionBid memory);

    function revealBids(
        bytes32[] calldata ids,
        uint64[] calldata prices,
        uint64[] calldata nonces
    ) external;

    function unlockBids(bytes32[] calldata ids) external;

    function unlockBids(address bidder, bytes32[] calldata ids) external;

    function getAllBids(
        bytes32[] calldata revealedBids,
        bytes32[] calldata expiredRolloverBids,
        bytes32[] calldata unrevealedBids
    )
        external
        returns (TermAuctionRevealedBid[] memory, TermAuctionBid[] memory);

    function auctionUnlockBid(
        bytes32 id,
        address bidder,
        address[] calldata bidCollateralTokens,
        uint64[] calldata amounts
    ) external;
}