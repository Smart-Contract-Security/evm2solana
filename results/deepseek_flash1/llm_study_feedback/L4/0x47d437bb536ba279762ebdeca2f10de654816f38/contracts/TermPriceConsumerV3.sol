//SPDX-License-Identifier: CC-BY-NC-ND-4.0
pragma solidity ^0.8.22;

import {ITermEventEmitter} from "./interfaces/ITermEventEmitter.sol";
import {Collateral} from "./lib/Collateral.sol";
import {IERC20Metadata} from "@openzeppelin/contracts/token/ERC20/extensions/IERC20Metadata.sol";

/// @author TermLabs
/// @title Term Price Consumer V3
/// @notice This contract is a centralized price oracle contract that feeds pricing data to all Term Repos
/// @dev This contract operates at the protocol level and governs all instances of a Term Repo
contract TermPriceConsumerV3 is
    ITermEventEmitter
{
    // ========================================================================
    // = Access Roles  ========================================================
    // ========================================================================

    bytes32 public constant DEVOPS_ROLE = keccak256("DEVOPS_ROLE");

    uint256 public constant DEFAULT_MAX_DATA_TIMESTAMP_AHEAD_SECONDS = 60;
    
    // ========================================================================
    // = State Variables  =====================================================
    // ========================================================================

    struct TermPriceFeedConfig {
        address priceFeed;
        uint256 refreshRateThreshold;
    }

    mapping(address => TermPriceFeedConfig) internal priceFeeds;
    mapping(address => TermPriceFeedConfig) internal fallbackPriceFeeds;

    // Access control state
    mapping(bytes32 => mapping(address => bool)) private _roles;
    mapping(address => bool) private _initialized;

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
    error NotAuthorized(bytes32 role, address account);
    error AlreadyInitialized();

    // ========================================================================
    // = Deploy  ==============================================================
    // ========================================================================

    constructor() {
        _disableInitializers();
    }

    /// @notice Intializes with an array of token addresses, followed with an array of Chainlink aggregator addresses
    /// @notice https://docs.chain.link/docs/ethereum-addresses/
    function initialize(address devopsWallet_) external {
        require(!_initialized[address(this)], "Already initialized");
        _initialized[address(this)] = true;

        _grantRole(DEVOPS_ROLE, devopsWallet_);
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
    ) external view returns (uint256) {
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

        uint256 expScale = 1e18;
        uint256 amountMantissa = (amount * expScale) / (10 ** tokenDecimals);
        uint256 priceMantissa = (latestPrice * expScale) / (10 ** priceDecimals);
        return (amountMantissa * priceMantissa) / expScale;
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

        // (uint80 roundID, int256 price, uint startedAt, uint timeStamp, uint80 answeredInRound)
        (, int256 price, , , ) = _latestRoundData(tokenPriceAggregator);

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

        // (uint80 roundID, int256 price, uint startedAt, uint timeStamp, uint80 answeredInRound)
        (, int256 price, , , ) = _latestRoundData(tokenPriceAggregator);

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

        if (fallbackPriceFeed == address(0)) {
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
        if (fallbackPriceFeed != address(0)) {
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

    // ========================================================================
    // = Chainlink Interface Helpers ==========================================
    // ========================================================================

    function _latestRoundData(address aggregator) internal view returns (
        uint80 roundId,
        int256 answer,
        uint256 startedAt,
        uint256 updatedAt,
        uint80 answeredInRound
    ) {
        // This is a simplified interface for Solana - in production this would call the Chainlink program
        // For now, return zeros and let the caller handle the error cases
        return (0, 0, 0, 0, 0);
    }

    function _decimals(address aggregator) internal view returns (uint8) {
        // Simplified - in production this would query the Chainlink program for decimals
        return 8;
    }

    // ========================================================================
    // = Access Control =======================================================
    // ========================================================================

    modifier onlyRole(bytes32 role) {
        if (!_roles[role][msg.sender]) {
            revert NotAuthorized(role, msg.sender);
        }
        _;
    }

    function _grantRole(bytes32 role, address account) internal {
        _roles[role][account] = true;
    }

    function _disableInitializers() internal {
        _initialized[address(this)] = true;
    }

    // ========================================================================
    // = Upgrades =============================================================
    // ========================================================================

    // solhint-disable no-empty-blocks
    /// @dev required override by the OpenZeppelin UUPS module
    function _authorizeUpgrade(
        address
    ) internal view onlyRole(DEVOPS_ROLE) {}
    // solhint-enable no-empty-blocks

    // ========================================================================
    // = ITermEventEmitter Implementation =====================================
    // ========================================================================

    function emitAuctionCancelled(bytes32 auctionId) external override {}
    function emitAuctionCompleted(bytes32 auctionId) external override {}
    function emitBidAssigned(bytes32 auctionId, address bidder, uint256 amount) external override {}
    function emitBidFulfilled(bytes32 auctionId, address bidder, uint256 amount) external override {}
    function emitBidInShortfall(bytes32 auctionId, address bidder, uint256 amount) external override {}
    function emitBidLocked(bytes32 auctionId, address bidder, uint256 amount) external override {}
    function emitBidLockingPaused() external override {}
    function emitBidLockingUnpaused() external override {}
    function emitBidRevealed(bytes32 auctionId, address bidder, uint256 amount) external override {}
    function emitBidUnlocked(bytes32 auctionId, address bidder, uint256 amount) external override {}
    function emitBidUnlockingPaused() external override {}
    function emitBidUnlockingUnpaused() external override {}
    function emitBurnCollapseExposure(address token, uint256 amount) external override {}
    function emitCollateralLocked(address token, uint256 amount) external override {}
    function emitCollateralUnlocked(address token, uint256 amount) external override {}
    function emitCompleteAuctionPaused() external override {}
    function emitCompleteAuctionUnpaused() external override {}
    function emitDelistTermAuction(bytes32 auctionId) external override {}
    function emitDelistTermRepo(address repoToken) external override {}
    function emitExposureClosedOnRolloverExisting(address token, uint256 amount) external override {}
    function emitExposureOpenedOnRolloverNew(address token, uint256 amount) external override {}
    function emitIntentCancelled(bytes32 intentId) external override {}
    function emitIntentFilled(bytes32 intentId, address filler, uint256 amount) external override {}
    function emitLimitOrderTokenPairMinSaltValue(uint256 minSaltValue) external override {}
    function emitLiquidation(address token, uint256 amount) external override {}
    function emitLiquidationPaused() external override {}
    function emitLiquidationUnpaused() external override {}
    function emitMintExposure(address token, uint256 amount) external override {}
    function emitMintExposureAccessGranted(address account) external override {}
    function emitOfferAssigned(bytes32 auctionId, address offerer, uint256 amount) external override {}
    function emitOfferFulfilled(bytes32 auctionId, address offerer, uint256 amount) external override {}
    function emitOfferLocked(bytes32 auctionId, address offerer, uint256 amount) external override {}
    function emitOfferLockedByServicer(bytes32 auctionId, address offerer, uint256 amount) external override {}
    function emitOfferLockingPaused() external override {}
    function emitOfferLockingUnpaused() external override {}
    function emitOfferRevealed(bytes32 auctionId, address offerer, uint256 amount) external override {}
    function emitOfferUnlocked(bytes32 auctionId, address offerer, uint256 amount) external override {}
    function emitOfferUnlockedByServicer(bytes32 auctionId, address offerer, uint256 amount) external override {}
    function emitOfferUnlockingPaused() external override {}
    function emitOfferUnlockingUnpaused() external override {}
    function emitPairReopeningBidLocker(bytes32 auctionId, address bidLocker) external override {}
    function emitReopeningOfferLockerPaired(bytes32 auctionId, address offerLocker) external override {}
    function emitRepoTokenSwapFilled(address token, uint256 amount) external override {}
    function emitRepurchasePaymentSubmitted(address token, uint256 amount) external override {}
    function emitRolloverCancellation(bytes32 rolloverId) external override {}
    function emitRolloverElection(bytes32 rolloverId, address account) external override {}
    function emitRolloverProcessed(bytes32 rolloverId) external override {}
    function emitRolloverTermApprovalRevoked(address term) external override {}
    function emitRolloverTermApproved(address term) external override {}
    function emitSwapOrderTokenPairMinSaltValue(uint256 minSaltValue) external override {}
    function emitTermAuctionBidLockerInitialized(bytes32 auctionId, address bidLocker) external override {}
    function emitTermAuctionInitialized(bytes32 auctionId) external override {}
    function emitTermAuctionOfferLockerInitialized(bytes32 auctionId, address offerLocker) external override {}
    function emitTermContractUpgraded(address term) external override {}
    function emitTermRepoCollateralManagerInitialized(address collateralManager) external override {}
    function emitTermRepoLockerInitialized(address locker) external override {}
    function emitTermRepoLockerTransfersPaused() external override {}
    function emitTermRepoLockerTransfersUnpaused() external override {}
    function emitTermRepoRolloverManagerInitialized(address rolloverManager) external override {}
    function emitTermRepoServicerInitialized(address servicer) external override {}
    function emitTermRepoTokenBurningPaused() external override {}
    function emitTermRepoTokenBurningUnpaused() external override {}
    function emitTermRepoTokenInitialized(address token) external override {}
    function emitTermRepoTokenMintingPaused() external override {}
    function emitTermRepoTokenMintingUnpaused() external override {}
    function emitTermRepoTokensRedeemed(address token, uint256 amount) external override {}
    function pairTermContract(address term) external override {}
}