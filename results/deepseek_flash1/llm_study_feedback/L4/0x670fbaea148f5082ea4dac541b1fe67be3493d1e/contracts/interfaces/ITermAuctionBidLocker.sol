//SPDX-License-Identifier: CC-BY-NC-ND-4.0
pragma solidity ^0.8.22;

interface ITermAuctionBidLocker {
    function termRepoId() external view returns (bytes32);

    function termAuctionId() external view returns (bytes32);

    function auctionEndTime() external view returns (uint256);

    function dayCountFractionMantissa() external view returns (uint256);

    function purchaseToken() external view returns (address);

    function collateralTokens(
        address token
    ) external view returns (bool);

    function termAuction() external view returns (address);

    function termRepoServicer() external view returns (address);

    // ========================================================================
    // = Interface/API ========================================================
    // ========================================================================

    /// @param bid A struct containing details of the bid
    function lockRolloverBid(
        bytes32 id,
        address bidder,
        address collateralToken,
        uint256 collateralAmount,
        uint256 principalAmount,
        uint256 rate,
        uint256 maturityTime,
        uint256 rolloverBidId
    ) external;

    /// @param bidSubmissions An array of bid submissions
    /// @return A bytes32 array of unique on chain bid ids.
    function lockBids(
        bytes32[] calldata bidIds,
        address[] calldata bidders,
        address[] calldata collateralTokens,
        uint256[] calldata collateralAmounts,
        uint256[] calldata principalAmounts,
        uint256[] calldata rates,
        uint256[] calldata maturityTimes
    ) external returns (bytes32[] memory);

    /// @param bidSubmissions An array of Term Auction bid submissions to borrow an amount of money at rate up to but not exceeding the bid rate
    /// @param referralAddress A user address that referred the submitter of this bid
    /// @return A bytes32 array of unique on chain bid ids.
    function lockBidsWithReferral(
        bytes32[] calldata bidIds,
        address[] calldata bidders,
        address[] calldata collateralTokens,
        uint256[] calldata collateralAmounts,
        uint256[] calldata principalAmounts,
        uint256[] calldata rates,
        uint256[] calldata maturityTimes,
        address referralAddress
    ) external returns (bytes32[] memory);

    /// @param bidder The address of the bidder
    /// @param bidSubmissions An array of Term Auction bid submissions to borrow an amount of money at rate up to but not exceeding the bid rate
    /// @param referralAddress A user address that referred the submitter of this bid
    /// @return A bytes32 array of unique on chain bid ids.
    function lockBidsWithReferral(
        address bidder,
        bytes32[] calldata bidIds,
        address[] calldata collateralTokens,
        uint256[] calldata collateralAmounts,
        uint256[] calldata principalAmounts,
        uint256[] calldata rates,
        uint256[] calldata maturityTimes,
        address referralAddress
    ) external returns (bytes32[] memory);

    /// @param id A bid Id
    /// @return A struct containing details of the locked bid
    function lockedBid(
        bytes32 id
    ) external view returns (
        address bidder,
        address collateralToken,
        uint256 collateralAmount,
        uint256 principalAmount,
        uint256 rate,
        uint256 maturityTime,
        uint256 rolloverBidId
    );

    /// @param ids An array of bid ids of the bids to reveal
    /// @param prices An array of the bid prices to reveal
    /// @param nonces An array of nonce values to generate bid price hashes
    function revealBids(
        bytes32[] calldata ids,
        uint256[] calldata prices,
        uint256[] calldata nonces
    ) external;

    /// @notice unlockBids unlocks multiple bids and returns funds to the borrower
    /// @param ids An array of ids to unlock
    function unlockBids(bytes32[] calldata ids) external;

    /// @notice unlockBids unlocks multiple bids and returns funds to the borrower
    /// @param bidder The address of the bidder
    /// @param ids An array of ids to unlock
    function unlockBids(address bidder, bytes32[] calldata ids) external;

    // ========================================================================
    // = Internal Interface/API ===============================================
    // ========================================================================

    /// @param revealedBids An array of the revealed offer ids
    /// @param expiredRolloverBids An array of the expired rollover bid ids
    /// @param unrevealedBids An array of the unrevealed offer ids
    /// @return An array of TermAuctionRevealedBid structs containing details of the revealed bids
    /// @return An array of TermAuctionBid structs containing details of the unrevealed bids
    function getAllBids(
        bytes32[] calldata revealedBids,
        bytes32[] calldata expiredRolloverBids,
        bytes32[] calldata unrevealedBids
    )
        external
        returns (
            bytes32[] memory revealedBidIds,
            address[] memory revealedBidders,
            uint256[] memory revealedPrices,
            uint256[] memory revealedNonces,
            bytes32[] memory unrevealedBidIds,
            address[] memory unrevealedBidders,
            address[] memory unrevealedCollateralTokens,
            uint256[] memory unrevealedCollateralAmounts,
            uint256[] memory unrevealedPrincipalAmounts,
            uint256[] memory unrevealedRates,
            uint256[] memory unrevealedMaturityTimes
        );

    /// @param id A bytes32 bid id
    /// @param bidder The address of the bidder
    /// @param bidCollateralTokens The addresses of the token used as collateral
    /// @param amounts The amounts of collateral tokens to unlock
    function auctionUnlockBid(
        bytes32 id,
        address bidder,
        address[] calldata bidCollateralTokens,
        uint256[] calldata amounts
    ) external;
}