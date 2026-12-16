//SPDX-License-Identifier: CC-BY-NC-ND-4.0
@program_id("TermPriceConsumerV3111111111111111111111111")
contract TermPriceConsumerV3 {

    bytes32 public constant DEVOPS_ROLE = keccak256("DEVOPS_ROLE");
    uint64 public constant DEFAULT_MAX_DATA_TIMESTAMP_AHEAD_SECONDS = 60;
    uint64 public constant expScale = 1e18;

    struct Exp {
        uint64 mantissa;
    }

    struct TermPriceFeedConfig {
        address priceFeed;
        uint64 refreshRateThreshold;
    }

    mapping(address => TermPriceFeedConfig) internal priceFeeds;
    mapping(address => TermPriceFeedConfig) internal fallbackPriceFeeds;
    mapping(bytes32 => mapping(address => bool)) internal roles;

    event SubscribePriceFeed(address token, address priceFeed);
    event UnsubscribePriceFeed(address token);
    event SubscribeFallbackPriceFeed(address token, address priceFeed);
    event UnsubscribeFallbackPriceFeed(address token);

    constructor() {}

    function _grantRole(bytes32 role, address account) internal {
        roles[role][account] = true;
    }

    function hasRole(bytes32 role, address account) public view returns (bool) {
        return roles[role][account];
    }

    modifier onlyRole(bytes32 role) {
        require(hasRole(role, tx.accounts.dataAccount.key), "Unauthorized");
        _;
    }

    function mul_(Exp memory a, Exp memory b) internal pure returns (Exp memory) {
        return Exp({mantissa: (a.mantissa * b.mantissa) / expScale});
    }

    function initialize(
        @mutableSigner address dataAccount,
        address devopsWallet_
    ) external {
        _grantRole(DEVOPS_ROLE, devopsWallet_);
    }

    function usdValueOfTokens(
        address token,
        uint64 amount
    ) external view returns (Exp memory) {
        require(priceFeeds[token].priceFeed != address(0), "NoPriceFeed");
        int64 latestPriceInt;
        uint8 priceDecimals;
        (latestPriceInt, priceDecimals) = _getLatestPrice(token);
        uint64 latestPrice = uint64(latestPriceInt);

        uint8 tokenDecimals = 9;

        return
            mul_(
                Exp({mantissa: (amount * expScale) / 10 ** tokenDecimals}),
                Exp({mantissa: (latestPrice * expScale) / 10 ** priceDecimals})
            );
    }

    function addNewTokenPriceFeedAndFallbackPriceFeed(
        @mutableSigner address dataAccount,
        address token,
        address tokenPriceAggregator,
        uint64 tokenPriceAggregatorRefreshRateThreshold,
        address fallbackPriceAggregator,
        uint64 fallbackPriceAggregatorRefreshRateThreshold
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

    function addNewTokenPriceFeed(
        @mutableSigner address dataAccount,
        address token,
        address tokenPriceAggregator,
        uint64 refreshRateThreshold
    ) external onlyRole(DEVOPS_ROLE) {
        _addNewTokenPriceFeed(
            token,
            tokenPriceAggregator,
            refreshRateThreshold
        );
    }

    function addNewTokenFallbackPriceFeed(
        @mutableSigner address dataAccount,
        address token,
        address tokenPriceAggregator,
        uint64 refreshRateThreshold
    ) external onlyRole(DEVOPS_ROLE) {
        _addNewTokenFallbackPriceFeed(
            token,
            tokenPriceAggregator,
            refreshRateThreshold
        );
    }

    function removeTokenPriceFeed(
        @mutableSigner address dataAccount,
        address token
    ) external onlyRole(DEVOPS_ROLE) {
        delete priceFeeds[token];
        emit UnsubscribePriceFeed(token);
    }

    function removeFallbackTokenPriceFeed(
        @mutableSigner address dataAccount,
        address token
    ) external onlyRole(DEVOPS_ROLE) {
        delete fallbackPriceFeeds[token];
        emit UnsubscribeFallbackPriceFeed(token);
    }

    function getPriceFeedConfig(address token) external view returns (
        address priceFeed,
        uint64 refreshRateThreshold
    ) {
        TermPriceFeedConfig memory config = priceFeeds[token];
        return (
            config.priceFeed,
            config.refreshRateThreshold
        );
    }

    function getFallbackPriceFeedConfig(address token) external view returns (
        address fallbackPriceFeed,
        uint64 refreshRateThreshold
    ) {
        TermPriceFeedConfig memory config = fallbackPriceFeeds[token];
        return (
            config.priceFeed,
            config.refreshRateThreshold
        );
    }

    function _addNewTokenPriceFeed(
        address token,
        address tokenPriceAggregator,
        uint64 refreshRateThreshold
    ) internal {
        require(
            tokenPriceAggregator != address(0),
            "Primary Price feed cannot be zero address"
        );

        TermPriceFeedConfig memory priceFeedConfig = TermPriceFeedConfig({
            priceFeed: tokenPriceAggregator,
            refreshRateThreshold: refreshRateThreshold
        });
        priceFeeds[token] = priceFeedConfig;
        emit SubscribePriceFeed(token, tokenPriceAggregator);
    }

    function _addNewTokenFallbackPriceFeed(
        address token,
        address tokenPriceAggregator,
        uint64 refreshRateThreshold
    ) internal {
        require(
            tokenPriceAggregator != address(0),
            "Fallback Price feed cannot be zero address"
        );

        TermPriceFeedConfig memory priceFeedConfig = TermPriceFeedConfig({
            priceFeed: tokenPriceAggregator,
            refreshRateThreshold: refreshRateThreshold
        });
        fallbackPriceFeeds[token] = priceFeedConfig;
        emit SubscribeFallbackPriceFeed(token, tokenPriceAggregator);
    }

    function _getLatestPrice(
        address token
    ) internal view returns (int64 latestPrice, uint8 decimals) {
        TermPriceFeedConfig memory pfConfig = priceFeeds[token];
        address priceFeedAddr = pfConfig.priceFeed;
        require(priceFeedAddr != address(0), "NoPriceFeed");

        int64 price = 1;
        uint64 lastUpdatedTimestamp = uint64(block.timestamp);
        uint8 priceDecimals = 8;

        address fallbackPriceFeedAddr = fallbackPriceFeeds[token].priceFeed;

        if (fallbackPriceFeedAddr == address(0)) {
            if (price <= 0) {
                require(false, "InvalidPrice");
            } else if (lastUpdatedTimestamp > block.timestamp + DEFAULT_MAX_DATA_TIMESTAMP_AHEAD_SECONDS) {
                require(false, "InvalidUpdateTimestamp");
            } else if (
                pfConfig.refreshRateThreshold == 0 ||
                (lastUpdatedTimestamp > block.timestamp) ||
                (block.timestamp - lastUpdatedTimestamp) <= pfConfig.refreshRateThreshold
            ) {
                return (price, priceDecimals);
            } else {
                require(false, "PricesStale");
            }
        }
        if (fallbackPriceFeedAddr != address(0)) {
            if (
                price > 0 && lastUpdatedTimestamp <= block.timestamp + DEFAULT_MAX_DATA_TIMESTAMP_AHEAD_SECONDS &&
                ((lastUpdatedTimestamp > block.timestamp) ||
                 (block.timestamp - lastUpdatedTimestamp) <= pfConfig.refreshRateThreshold)
            ) {
                return (price, priceDecimals);
            }

            int64 fallbackPrice = 1;
            uint64 fallbackLastUpdatedTimestamp = uint64(block.timestamp);
            uint8 fallbackDecimals = 8;

            if (fallbackPrice <= 0) {
                require(false, "InvalidPrice");
            } else if (fallbackLastUpdatedTimestamp > block.timestamp + DEFAULT_MAX_DATA_TIMESTAMP_AHEAD_SECONDS) {
                require(false, "InvalidUpdateTimestamp");
            } else if (
                fallbackPriceFeeds[token].refreshRateThreshold == 0 ||
                (fallbackLastUpdatedTimestamp > block.timestamp) ||
                (block.timestamp - fallbackLastUpdatedTimestamp) <= fallbackPriceFeeds[token].refreshRateThreshold
            ) {
                return (fallbackPrice, fallbackDecimals);
            } else {
                require(false, "PricesStale");
            }
        }
        return (price, priceDecimals);
    }

    function _authorizeUpgrade(
        address newImplementation
    ) internal view onlyRole(DEVOPS_ROLE) {}
}