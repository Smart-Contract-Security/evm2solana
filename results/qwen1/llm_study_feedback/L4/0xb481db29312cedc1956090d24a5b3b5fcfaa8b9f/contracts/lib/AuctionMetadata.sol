//SPDX-License-Identifier: CC-BY-NC-ND-4.0
pragma solidity ^0.8.22;

struct AuctionMetadata {
    bytes32 termAuctionId;
    uint64 auctionClearingRate;
    uint64 auctionClearingBlockTimestamp;
}