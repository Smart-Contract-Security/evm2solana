//SPDX-License-Identifier: CC-BY-NC-ND-4.0
pragma solidity ^0.8.22;

struct AuctionMetadata {
    bytes32 auctionId;
    uint256 clearingRate;
}

interface ITermController {
    function getTreasuryAddress() external view returns (address);

    function getProtocolReserveAddress() external view returns (address);

    function isTermDeployed(
        address contractAddress
    ) external view returns (bool);

    function isFactoryDeployed(
        address contractAddress
    ) external view returns (bool);

    function registeredRepoIds(bytes32 repoId) external view returns (bool);

    function registeredAuctionIds(bytes32 auctionId) external view returns (bool);

    function isTermApproved(
        address contractAddress
    ) external view returns (bool);

    function getTermAuctionResults(
        bytes32 termRepoId
    )
        external
        view
        returns (AuctionMetadata[] memory auctionMetadata, uint8 numOfAuctions);

    function termContractsPaused() external view returns (bool);

    function pairAuction(address auction) external;

    function updateTreasuryAddress(address treasuryWallet) external;

    function updateProtocolReserveAddress(
        address protocolReserveAddress
    ) external;

    function markTermDeployed(address termContract) external;

    function unmarkTermDeployed(address termContract) external;

    function markTermFactoryDeployed(
        address factoryDeployedContract
    ) external;

    function unmarkTermFactoryDeployed(
        address factoryDeployedContract
    ) external;

    function pauseTermContracts() external;

    function registerRepoId(bytes32 repoId) external;

    function registerAuctionId(bytes32 auctionId) external;

    function unpauseTermContracts() external;

    function markTermApproved(address termContract) external;

    function unmarkTermApproved(address termContract) external;

    function verifyMintExposureAccess(
        address authedUser
    ) external view returns (bool);

    function recordAuctionResult(
        bytes32 termId,
        bytes32 auctionId,
        uint256 auctionClearingRate
    ) external;
}