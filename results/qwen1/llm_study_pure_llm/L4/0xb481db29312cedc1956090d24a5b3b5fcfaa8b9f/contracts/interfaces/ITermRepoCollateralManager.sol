//SPDX-License-Identifier: CC-BY-NC-ND-4.0
pragma solidity ^0.8.22;

struct Exp {
    uint256 mantissa;
}

interface ITermRepoLocker {}

interface ITermController {}

interface ITermRepoCollateralManager {

    function termRepoLocker() external view returns (ITermRepoLocker);

    function maintenanceCollateralRatios(
        address
    ) external view returns (uint256);

    function initialCollateralRatios(address) external view returns (uint256);

    function numOfAcceptedCollateralTokens() external view returns (uint8);

    function collateralTokens(uint256 index) external view returns (address);

    function encumberedCollateralRemaining() external view returns (bool);

    function termController() external view returns (ITermController);

    function auctionLockCollateral(
        address sender,
        address collateralToken,
        uint256 amount
    ) external;

    function auctionUnlockCollateral(
        address sender,
        address collateralToken,
        uint256 amount
    ) external;

    function encumberExistingCollateral(
        address borrower
    ) external;

    function transferRolloverCollateral(
        address borrower,
        uint256 rolloverProportion,
        address rolloverTermRepoLocker
    ) external returns (address[] memory, uint256[] memory);

    function acceptRolloverCollateral(
        address borrower,
        address collateralToken,
        uint256 amount
    ) external;

    function approveRolloverAuction(address rolloverAuction) external;

    function externalLockCollateral(
        address collateralToken,
        uint256 amount
    ) external;

    function externalLockCollateral(
        address borrower,
        address collateralToken,
        uint256 amount
    ) external;

    function externalUnlockCollateral(
        address collateralToken,
        uint256 amount
    ) external;

    function externalUnlockCollateral(
        address borrower,
        address collateralToken,
        uint256 amount
    ) external;

    function getCollateralMarketValue(
        address borrower
    ) external view returns (uint256);

    function unlockCollateralOnRepurchase(address borrower) external;

    function journalBidCollateralToCollateralManager(
        address borrower,
        address[] calldata collateralTokenAddresses,
        uint256[] calldata collateralTokenAmounts
    ) external;

    function mintOpenExposureLockCollateral(
        address borrower,
        address sender,
        address collateralToken,
        uint256 amount
    ) external;

    function calculateMintableExposure(
        address collateralToken,
        uint256 amountToLock
    ) external view returns (Exp memory);

    function getCollateralBalance(
        address borrower,
        address collateralToken
    ) external view returns (uint256);

    function getCollateralBalances(
        address borrower
    ) external view returns (address[] memory, uint256[] memory);

    function batchDefault(
        address borrower,
        uint256[] calldata closureAmounts
    ) external;

    function batchLiquidation(
        address borrower,
        uint256[] calldata closureAmounts
    ) external;

    function batchLiquidationWithRepoToken(
        address borrower,
        uint256[] calldata closureRepoTokenAmounts
    ) external;
}