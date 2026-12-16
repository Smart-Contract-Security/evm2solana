//SPDX-License-Identifier: CC-BY-NC-ND-4.0
pragma solidity ^0.8.22;

import {ITermEventEmitter} from "./interfaces/ITermEventEmitter.sol";
import {Collateral} from "./lib/Collateral.sol";
import {ExponentialNoError} from "./lib/ExponentialNoError.sol";
import {AggregatorV3Interface} from "@chainlink/contracts/src/v0.8/shared/interfaces/AggregatorV3Interface.sol";
import {IERC20Metadata} from "@openzeppelin/contracts/token/ERC20/extensions/IERC20Metadata.sol";

/// @author TermLabs
/// @title Term Price Consumer V3
/// @notice This contract is a centralized price oracle contract that feeds pricing data to all Term Repos
/// @dev This contract operates at the protocol level and governs all instances of a Term Repo
contract TermPriceConsumerV3 is
    ITermEventEmitter,
    ExponentialNoError
{
    // ========================================================================
    // = Access Roles  ========================================================
    // ========================================================================

    bytes32 public constant DEVOPS_ROLE = keccak256("DEVOPS_ROLE");

    uint256 public constant DEFAULT_MAX_DATA_TIMESTAMP_AHEAD_SECONDS = 60;
    
    // ========================================================================
    // = Events  ==============================================================
    // ========================================================================

    event SubscribePriceFeed(address indexed token, address indexed priceFeed);
    event UnsubscribePriceFeed(address indexed token);
    event SubscribeFallbackPriceFeed(address indexed token, address indexed priceFeed);
    event UnsubscribeFallbackPriceFeed(address indexed token);

    // ========================================================================
    // = Errors  ==============================================================
    // ========================================================================

    error NoPriceFeed(address token);
    error InvalidPrice();
    error InvalidUpdateTimestamp();
    error PricesStale();

    // ========================================================================
    // = Structs  =============================================================
    // ========================================================================

    struct TermPriceFeedConfig {
        address priceFeed;
        uint256 refreshRateThreshold;
    }

    // ========================================================================
    // = State Variables  =====================================================
    // ========================================================================

    mapping(address => TermPriceFeedConfig) internal priceFeeds;
    mapping(address => TermPriceFeedConfig) internal fallbackPriceFeeds;

    address private devopsWallet;
    bool private initialized;

    // ========================================================================
    // = Modifiers  ===========================================================
    // ========================================================================

    modifier onlyRole(bytes32 role) {
        require(hasRole(role, msg.sender), "AccessControl: sender missing role");
        _;
    }

    modifier initializer() {
        require(!initialized, "Already initialized");
        initialized = true;
        _;
    }

    // ========================================================================
    // = Deploy  ==============================================================
    // ========================================================================

    constructor() {
        initialized = true;
    }

    /// @notice Intializes with an array of token addresses, followed with an array of Chainlink aggregator addresses
    /// @notice https://docs.chain.link/docs/ethereum-addresses/
    function initialize(address devopsWallet_) external initializer {
        devopsWallet = devopsWallet_;
    }

    // ========================================================================
    // = Interface/API ========================================================
    // ========================================================================

    /// @notice A function to return current market value given a token address and an amount
    /// @param token The address of the token to query
    /// @param amount The amount tokens to value
    /// @return The current market value of tokens at the specified amount, in USD
    function usdValueOfTokens(
        address token,
        uint256 amount
    ) external view returns (Exp memory) {
        if (address(priceFeeds[token].priceFeed) == address(0)) {
            revert NoPriceFeed(token);
        }
        int256 latestPriceInt;
        uint8 priceDecimals;
        (latestPriceInt, priceDecimals) = _getLatestPrice(token);
        uint256 latestPrice = uint256(latestPriceInt);

        IERC20Metadata tokenInstance = IERC20Metadata(
            token
        );
        uint8 tokenDecimals = tokenInstance.decimals();

        return
            mul_(
                Exp({mantissa: (amount * expScale) / 10 ** tokenDecimals}),
                Exp({mantissa: (latestPrice * expScale) / 10 ** priceDecimals})
            );
    }

    // ========================================================================
    // = Admin Functions ======================================================
    // ========================================================================

    /// @param token The address of the token to add a price feed for
    /// @param tokenPriceAggregator The price aggregator address for token to be added
    /// @param tokenPriceAggregatorRefreshRateThreshold Refresh threshold in seconds for primary price feed updates beyond which price is stale
    /// @param fallbackPriceAggregator The fallback  price aggregator address for token to be added
    /// @param fallbackPriceAggregatorRefreshRateThreshold Refresh threshold for fallback price feed updates beyond which price is stale

    function addNewTokenPriceFeedAndFallbackPriceFeed(
        address token,
        address tokenPriceAggregator,
        uint256 tokenPriceAggregatorRefreshRateThreshold,
        address fallbackPriceAggregator,
        uint256 fallbackPriceAggregatorRefreshRateThreshold
    ) external onlyRole(DEVOPS_ROLE) {
        _addNewTokenPriceFeed(
            token,
            tokenPriceAggregator,
            tokenPriceAggregatorRefreshRateThreshold
        );
        _addNewTokenFallbackPriceFeed(
            token,
            fallbackPriceAggregator,
            fallbackPriceAggregatorRefreshRateThreshold
        );
    }

    /// @param token The address of the token to add a price feed for
    /// @param tokenPriceAggregator The proxy price aggregator address for token to be added
    /// @param refreshRateThreshold Refresh threshold in seconds for primary price feed updates beyond which price is stale

    function addNewTokenPriceFeed(
        address token,
        address tokenPriceAggregator,
        uint256 refreshRateThreshold
    ) external onlyRole(DEVOPS_ROLE) {
        _addNewTokenPriceFeed(
            token,
            tokenPriceAggregator,
            refreshRateThreshold
        );
    }

    /// @param token The address of the token to add a price feed for
    /// @param tokenPriceAggregator The proxy price aggregator address for token to be added
    /// @param refreshRateThreshold Refresh threshold in seconds for fallback price feed updates beyond which price is stale
    function addNewTokenFallbackPriceFeed(
        address token,
        address tokenPriceAggregator,
        uint256 refreshRateThreshold
    ) external onlyRole(DEVOPS_ROLE) {
        _addNewTokenFallbackPriceFeed(
            token,
            tokenPriceAggregator,
            refreshRateThreshold
        );
    }

    /// @param token The address of the token whose price feed needs to be removed
    function removeTokenPriceFeed(
        address token
    ) external onlyRole(DEVOPS_ROLE) {
        delete priceFeeds[token];
        emit UnsubscribePriceFeed(token);
    }

    /// @param token The address of the token whose price feed needs to be removed
    function removeFallbackTokenPriceFeed(
        address token
    ) external onlyRole(DEVOPS_ROLE) {
        delete fallbackPriceFeeds[token];
        emit UnsubscribeFallbackPriceFeed(token);
    }

    // ========================================================================
    // = Public Functions  ====================================================
    // ========================================================================

    /// @notice Get the primary price feed configuration for a token
    /// @param token The address of the token to query
    /// @return priceFeed The address of the primary price feed aggregator
    /// @return refreshRateThreshold The refresh rate threshold in seconds
    function getPriceFeedConfig(address token) external view returns (
        address priceFeed,
        uint256 refreshRateThreshold
    ) {
        TermPriceFeedConfig memory config = priceFeeds[token];
        return (
            address(config.priceFeed),
            config.refreshRateThreshold
        );
    }

    /// @notice Get the fallback price feed configuration for a token
    /// @param token The address of the token to query
    /// @return fallbackPriceFeed The address of the fallback price feed aggregator
    /// @return refreshRateThreshold The refresh rate threshold in seconds
    function getFallbackPriceFeedConfig(address token) external view returns (
        address fallbackPriceFeed,
        uint256 refreshRateThreshold
    ) {
        TermPriceFeedConfig memory config = fallbackPriceFeeds[token];
        return (
            address(config.priceFeed),
            config.refreshRateThreshold
        );
    }

    // ========================================================================
    // = Internal Functions  ==================================================
    // ========================================================================

    /// @param token The address of the token to add a price feed for
    /// @param tokenPriceAggregator The proxy price aggregator address for token to be added
    /// @param refreshRateThreshold Refresh threshold in seconds for primary price feed updates beyond which price is stale
    function _addNewTokenPriceFeed(
        address token,
        address tokenPriceAggregator,
        uint256 refreshRateThreshold
    ) internal {
        require(
            tokenPriceAggregator != address(0),
            "Primary Price feed cannot be zero address"
        );
        address priceFeed = tokenPriceAggregator;

        // (uint80 roundID, int256 price, uint startedAt, uint timeStamp, uint80 answeredInRound)
        (, int256 price, , , ) = _latestRoundData(priceFeed);

        if (price <= 0) {
            revert InvalidPrice();
        }
        TermPriceFeedConfig memory priceFeedConfig = TermPriceFeedConfig({
            priceFeed: tokenPriceAggregator,
            refreshRateThreshold: refreshRateThreshold
        });
        priceFeeds[token] = priceFeedConfig;
        emit SubscribePriceFeed(token, tokenPriceAggregator);
    }

    /// @param token The address of the token to add a price feed for
    /// @param tokenPriceAggregator The proxy price aggregator address for token to be added
    /// @param refreshRateThreshold Refresh threshold in seconds for fallback price feed updates beyond which price is stale
    function _addNewTokenFallbackPriceFeed(
        address token,
        address tokenPriceAggregator,
        uint256 refreshRateThreshold
    ) internal {
        require(
            tokenPriceAggregator != address(0),
            "Fallback Price feed cannot be zero address"
        );
        address priceFeed = tokenPriceAggregator;

        // (uint80 roundID, int256 price, uint startedAt, uint timeStamp, uint80 answeredInRound)
        (, int256 price, , , ) = _latestRoundData(priceFeed);

        if (price <= 0) {
            revert InvalidPrice();
        }

        TermPriceFeedConfig memory priceFeedConfig = TermPriceFeedConfig({
            priceFeed: tokenPriceAggregator,
            refreshRateThreshold: refreshRateThreshold
        });
        fallbackPriceFeeds[token] = priceFeedConfig;
        emit SubscribeFallbackPriceFeed(token, tokenPriceAggregator);
    }

    /// @return latestPrice The latest price from price aggregator
    /// @return decimals The decimals in the price
    function _getLatestPrice(
        address token
    ) internal view returns (int256 latestPrice, uint8 decimals) {
        (
            ,
            // uint80 roundID
            int256 price, // uint startedAt // //uint timeStamp// //uint80 answeredInRound//
            ,
            uint256 lastUpdatedTimestamp,

        ) = _latestRoundData(priceFeeds[token].priceFeed);

        address fallbackPriceFeed = fallbackPriceFeeds[token]
            .priceFeed;

        if (address(fallbackPriceFeed) == address(0)) {
            if (price <= 0) {
                revert InvalidPrice();
            } else if (lastUpdatedTimestamp > block.timestamp + DEFAULT_MAX_DATA_TIMESTAMP_AHEAD_SECONDS) {
                revert InvalidUpdateTimestamp();
            } else if (
                priceFeeds[token].refreshRateThreshold == 0 ||
                (lastUpdatedTimestamp > block.timestamp) ||
                (block.timestamp - lastUpdatedTimestamp) <= priceFeeds[token].refreshRateThreshold
            ) {
                return (price, _decimals(priceFeeds[token].priceFeed)); // Use primary price feed if there is no fallback price feed and update within refresh rate.
            } else {
                revert PricesStale(); // Price is stale if outside of refresh rate.
            }
        }
        if (address(fallbackPriceFeed) != address(0)) {
            if (
                price > 0 && lastUpdatedTimestamp <= block.timestamp + DEFAULT_MAX_DATA_TIMESTAMP_AHEAD_SECONDS &&
                ((lastUpdatedTimestamp > block.timestamp) ||
                 (block.timestamp - lastUpdatedTimestamp) <= priceFeeds[token].refreshRateThreshold)
            ) {
                return (price, _decimals(priceFeeds[token].priceFeed)); // Return primary price feed if it is not stale
            }

            (
                ,
                int256 fallbackPrice,
                ,
                uint256 fallbackLastUpdatedTimestamp,

            ) = _latestRoundData(fallbackPriceFeed);

            if (fallbackPrice <= 0) {
                revert InvalidPrice();
            } else if (fallbackLastUpdatedTimestamp > block.timestamp + DEFAULT_MAX_DATA_TIMESTAMP_AHEAD_SECONDS) {
                revert InvalidUpdateTimestamp();
            } else if (
                fallbackPriceFeeds[token].refreshRateThreshold == 0 ||
                (fallbackLastUpdatedTimestamp > block.timestamp) ||
                (block.timestamp - fallbackLastUpdatedTimestamp) <= fallbackPriceFeeds[token].refreshRateThreshold
            ) {
                return (fallbackPrice, _decimals(fallbackPriceFeed)); // Use fallback price feed if primary price feed unavailable
            } else {
                revert PricesStale();
            }
        }
    }

    function _latestRoundData(address priceFeed) internal view returns (
        uint80 roundID,
        int256 price,
        uint256 startedAt,
        uint256 timeStamp,
        uint80 answeredInRound
    ) {
        // This is a stub - in a real implementation this would call the Chainlink aggregator
        // For Solana, this would need to be implemented with an external program call
        return (0, 0, 0, 0, 0);
    }

    function _decimals(address priceFeed) internal view returns (uint8) {
        // This is a stub - in a real implementation this would call the Chainlink aggregator
        return 8;
    }

    // ========================================================================
    // = Access Control Helpers ===============================================
    // ========================================================================

    function hasRole(bytes32 role, address account) internal view returns (bool) {
        if (role == DEVOPS_ROLE) {
            return account == devopsWallet;
        }
        return false;
    }

    function _grantRole(bytes32 role, address account) internal {
        if (role == DEVOPS_ROLE) {
            devopsWallet = account;
        }
    }

    // ========================================================================
    // = ITermEventEmitter Implementation =====================================
    // ========================================================================

    function emitAuctionCancelled(bytes32 auctionId) external override {
        emit AuctionCancelled(auctionId);
    }

    function emitAuctionCompleted(bytes32 auctionId) external override {
        emit AuctionCompleted(auctionId);
    }

    function emitBidAssigned(bytes32 auctionId, address bidder, uint256 bidAmount) external override {
        emit BidAssigned(auctionId, bidder, bidAmount);
    }

    function emitBidFulfilled(bytes32 auctionId, address bidder, uint256 bidAmount) external override {
        emit BidFulfilled(auctionId, bidder, bidAmount);
    }

    function emitBidInShortfall(bytes32 auctionId, address bidder, uint256 bidAmount) external override {
        emit BidInShortfall(auctionId, bidder, bidAmount);
    }

    function emitBidLocked(bytes32 auctionId, address bidder, uint256 bidAmount) external override {
        emit BidLocked(auctionId, bidder, bidAmount);
    }

    function emitBidLockingPaused() external override {
        emit BidLockingPaused();
    }

    function emitBidLockingUnpaused() external override {
        emit BidLockingUnpaused();
    }

    function emitBidRevealed(bytes32 auctionId, address bidder, uint256 bidAmount) external override {
        emit BidRevealed(auctionId, bidder, bidAmount);
    }

    function emitBidUnlocked(bytes32 auctionId, address bidder, uint256 bidAmount) external override {
        emit BidUnlocked(auctionId, bidder, bidAmount);
    }

    function emitBidUnlockingPaused() external override {
        emit BidUnlockingPaused();
    }

    function emitBidUnlockingUnpaused() external override {
        emit BidUnlockingUnpaused();
    }

    function emitBurnCollapseExposure(address token, uint256 amount) external override {
        emit BurnCollapseExposure(token, amount);
    }

    function emitCollateralLocked(address token, uint256 amount) external override {
        emit CollateralLocked(token, amount);
    }

    function emitCollateralUnlocked(address token, uint256 amount) external override {
        emit CollateralUnlocked(token, amount);
    }

    function emitCompleteAuctionPaused() external override {
        emit CompleteAuctionPaused();
    }

    function emitCompleteAuctionUnpaused() external override {
        emit CompleteAuctionUnpaused();
    }

    function emitDelistTermAuction(bytes32 auctionId) external override {
        emit DelistTermAuction(auctionId);
    }

    function emitDelistTermRepo(address repoToken) external override {
        emit DelistTermRepo(repoToken);
    }

    function emitExposureClosedOnRolloverExisting(address token, uint256 amount) external override {
        emit ExposureClosedOnRolloverExisting(token, amount);
    }

    function emitExposureOpenedOnRolloverNew(address token, uint256 amount) external override {
        emit ExposureOpenedOnRolloverNew(token, amount);
    }

    function emitIntentCancelled(bytes32 intentId) external override {
        emit IntentCancelled(intentId);
    }

    function emitIntentFilled(bytes32 intentId, address filler, uint256 amount) external override {
        emit IntentFilled(intentId, filler, amount);
    }

    function emitLimitOrderTokenPairMinSaltValue(uint256 minSaltValue) external override {
        emit LimitOrderTokenPairMinSaltValue(minSaltValue);
    }

    function emitLiquidation(address token, uint256 amount) external override {
        emit Liquidation(token, amount);
    }

    function emitLiquidationPaused() external override {
        emit LiquidationPaused();
    }

    function emitLiquidationUnpaused() external override {
        emit LiquidationUnpaused();
    }

    function emitMintExposure(address token, uint256 amount) external override {
        emit MintExposure(token, amount);
    }

    function emitMintExposureAccessGranted(address account) external override {
        emit MintExposureAccessGranted(account);
    }

    function emitOfferAssigned(bytes32 auctionId, address offerer, uint256 offerAmount) external override {
        emit OfferAssigned(auctionId, offerer, offerAmount);
    }

    function emitOfferFulfilled(bytes32 auctionId, address offerer, uint256 offerAmount) external override {
        emit OfferFulfilled(auctionId, offerer, offerAmount);
    }

    function emitOfferLocked(bytes32 auctionId, address offerer, uint256 offerAmount) external override {
        emit OfferLocked(auctionId, offerer, offerAmount);
    }

    function emitOfferLockedByServicer(bytes32 auctionId, address offerer, uint256 offerAmount) external override {
        emit OfferLockedByServicer(auctionId, offerer, offerAmount);
    }

    function emitOfferLockingPaused() external override {
        emit OfferLockingPaused();
    }

    function emitOfferLockingUnpaused() external override {
        emit OfferLockingUnpaused();
    }

    function emitOfferRevealed(bytes32 auctionId, address offerer, uint256 offerAmount) external override {
        emit OfferRevealed(auctionId, offerer, offerAmount);
    }

    function emitOfferUnlocked(bytes32 auctionId, address offerer, uint256 offerAmount) external override {
        emit OfferUnlocked(auctionId, offerer, offerAmount);
    }

    function emitOfferUnlockedByServicer(bytes32 auctionId, address offerer, uint256 offerAmount) external override {
        emit OfferUnlockedByServicer(auctionId, offerer, offerAmount);
    }

    function emitOfferUnlockingPaused() external override {
        emit OfferUnlockingPaused();
    }

    function emitOfferUnlockingUnpaused() external override {
        emit OfferUnlockingUnpaused();
    }

    function emitPairReopeningBidLocker(bytes32 auctionId, address bidLocker) external override {
        emit PairReopeningBidLocker(auctionId, bidLocker);
    }

    function emitReopeningOfferLockerPaired(bytes32 auctionId, address offerLocker) external override {
        emit ReopeningOfferLockerPaired(auctionId, offerLocker);
    }

    function emitRepoTokenSwapFilled(bytes32 swapId, address filler, uint256 amount) external override {
        emit RepoTokenSwapFilled(swapId, filler, amount);
    }

    function emitRepurchasePaymentSubmitted(bytes32 auctionId, address payer, uint256 amount) external override {
        emit RepurchasePaymentSubmitted(auctionId, payer, amount);
    }

    function emitRolloverCancellation(bytes32 rolloverId) external override {
        emit RolloverCancellation(rolloverId);
    }

    function emitRolloverElection(bytes32 rolloverId, address voter, bool approve) external override {
        emit RolloverElection(rolloverId, voter, approve);
    }

    function emitRolloverProcessed(bytes32 rolloverId) external override {
        emit RolloverProcessed(rolloverId);
    }

    function emitRolloverTermApprovalRevoked(bytes32 rolloverId) external override {
        emit RolloverTermApprovalRevoked(rolloverId);
    }

    function emitRolloverTermApproved(bytes32 rolloverId) external override {
        emit RolloverTermApproved(rolloverId);
    }

    function emitSwapOrderTokenPairMinSaltValue(uint256 minSaltValue) external override {
        emit SwapOrderTokenPairMinSaltValue(minSaltValue);
    }

    function emitTermAuctionBidLockerInitialized(bytes32 auctionId, address bidLocker) external override {
        emit TermAuctionBidLockerInitialized(auctionId, bidLocker);
    }

    function emitTermAuctionInitialized(bytes32 auctionId) external override {
        emit TermAuctionInitialized(auctionId);
    }

    function emitTermAuctionOfferLockerInitialized(bytes32 auctionId, address offerLocker) external override {
        emit TermAuctionOfferLockerInitialized(auctionId, offerLocker);
    }

    function emitTermContractUpgraded(address termContract) external override {
        emit TermContractUpgraded(termContract);
    }

    function emitTermRepoCollateralManagerInitialized(address collateralManager) external override {
        emit TermRepoCollateralManagerInitialized(collateralManager);
    }

    function emitTermRepoLockerInitialized(address locker) external override {
        emit TermRepoLockerInitialized(locker);
    }

    function emitTermRepoLockerTransfersPaused() external override {
        emit TermRepoLockerTransfersPaused();
    }

    function emitTermRepoLockerTransfersUnpaused() external override {
        emit TermRepoLockerTransfersUnpaused();
    }

    function emitTermRepoRolloverManagerInitialized(address rolloverManager) external override {
        emit TermRepoRolloverManagerInitialized(rolloverManager);
    }

    function emitTermRepoServicerInitialized(address servicer) external override {
        emit TermRepoServicerInitialized(servicer);
    }

    function emitTermRepoTokenBurningPaused() external override {
        emit TermRepoTokenBurningPaused();
    }

    function emitTermRepoTokenBurningUnpaused() external override {
        emit TermRepoTokenBurningUnpaused();
    }

    function emitTermRepoTokenInitialized(address token) external override {
        emit TermRepoTokenInitialized(token);
    }

    function emitTermRepoTokenMintingPaused() external override {
        emit TermRepoTokenMintingPaused();
    }

    function emitTermRepoTokenMintingUnpaused() external override {
        emit TermRepoTokenMintingUnpaused();
    }

    function emitTermRepoTokensRedeemed(address token, uint256 amount) external override {
        emit TermRepoTokensRedeemed(token, amount);
    }

    function pairTermContract(address termContract) external override {
        emit TermContractUpgraded(termContract);
    }
}