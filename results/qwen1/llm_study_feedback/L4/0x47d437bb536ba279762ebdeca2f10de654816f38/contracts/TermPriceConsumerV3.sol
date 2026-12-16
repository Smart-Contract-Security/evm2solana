//SPDX-License-Identifier: CC-BY-NC-ND-4.0
pragma solidity ^0.8.22;

struct Exp {
    uint256 mantissa;
}

interface ITermPriceOracle {
    function usdValueOfTokens(address token, uint256 amount) external view returns (Exp memory);
}

interface ITermPriceOracleEvents {
    event SubscribePriceFeed(address indexed token, address indexed priceFeed);
    event UnsubscribePriceFeed(address indexed token);
    event SubscribeFallbackPriceFeed(address indexed token, address indexed priceFeed);
    event UnsubscribeFallbackPriceFeed(address indexed token);
}

struct Collateral {
    address token;
    uint256 amount;
}

uint256 constant expScale = 1e18;

function mul_(Exp memory a, Exp memory b) pure returns (Exp memory) {
    return Exp({mantissa: (a.mantissa * b.mantissa) / expScale});
}

struct TermPriceFeedConfig {
    address priceFeed;
    uint256 refreshRateThreshold;
}

contract Initializable {
    bool private _initialized;
    bool private _initializing;

    modifier initializer() {
        require(!_initialized);
        _initialized = true;
        _initializing = true;
        _;
        _initializing = false;
    }

    function _disableInitializers() internal {
        _initialized = true;
    }
}

contract AccessControlUpgradeable {
    mapping(bytes32 => mapping(address => bool)) private _roles;

    function __AccessControl_init() internal {}

    function _grantRole(bytes32 role, address account) internal {
        _roles[role][account] = true;
    }

    modifier onlyRole(bytes32 role) {
        require(_roles[role][tx.accounts.signer.key]);
        _;
    }

    function hasRole(bytes32 role, address account) public view returns (bool) {
        return _roles[role][account];
    }
}

abstract contract UUPSUpgradeable {
    function __UUPSUpgradeable_init() internal {}
    function _authorizeUpgrade(address newImplementation) internal virtual;
}

contract Versionable {
    function version() public pure virtual returns (string memory) {
        return "1.0.0";
    }
}

interface IERC20Metadata {
    function name() external view returns (string memory);
    function symbol() external view returns (string memory);
    function decimals() external view returns (uint8);
    function totalSupply() external view returns (uint256);
    function balanceOf(address account) external view returns (uint256);
    function transfer(address to, uint256 amount) external returns (bool);
    function allowance(address owner, address spender) external view returns (uint256);
    function approve(address spender, uint256 amount) external returns (bool);
    function transferFrom(address from, address to, uint256 amount) external returns (bool);
}

interface AggregatorV3Interface {
    function decimals() external view returns (uint8);
    function description() external view returns (string memory);
    function version() external view returns (uint256);
    function getRoundData(uint80 _roundId) external view returns (
        uint80 roundId,
        int256 answer,
        uint256 startedAt,
        uint256 updatedAt,
        uint80 answeredInRound
    );
    function latestRoundData() external view returns (
        uint80 roundId,
        int256 answer,
        uint256 startedAt,
        uint256 updatedAt,
        uint80 answeredInRound
    );
}

/// @author TermLabs
/// @title Term Price Consumer V3
/// @notice This contract is a centralized price oracle contract that feeds pricing data to all Term Repos
/// @dev This contract operates at the protocol level and governs all instances of a Term Repo
@program_id("TermPric111111111111111111111111111111111")
contract TermPriceConsumerV3 is
    ITermPriceOracle,
    ITermPriceOracleEvents,
    Initializable,
    UUPSUpgradeable,
    AccessControlUpgradeable,
    Versionable
{
    // ========================================================================
    // = Access Roles  ========================================================
    // ========================================================================

    bytes32 public constant DEVOPS_ROLE = keccak256("DEVOPS_ROLE");

    uint256 public constant DEFAULT_MAX_DATA_TIMESTAMP_AHEAD_SECONDS = 60;
    // ========================================================================
    // = State Variables  =====================================================
    // ========================================================================

    mapping(address => TermPriceFeedConfig) internal priceFeeds;
    mapping(address => TermPriceFeedConfig) internal fallbackPriceFeeds;

    // ========================================================================
    // = Deploy  ==============================================================
    // ========================================================================

    /// @custom:oz-upgrades-unsafe-allow constructor
    @payer(payer)
    constructor() {
        _disableInitializers();
    }

    /// @notice Intializes with an array of token addresses, followed with an array of Chainlink aggregator addresses
    /// @notice https://docs.chain.link/docs/ethereum-addresses/
    function initialize(address devopsWallet_) external initializer {
        UUPSUpgradeable.__UUPSUpgradeable_init();
        AccessControlUpgradeable.__AccessControl_init();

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
    ) external view override returns (Exp memory) {
        if (priceFeeds[token].priceFeed == address(0)) {
            revert("NoPriceFeed");
        }
        int256 latestPriceInt;
        uint8 priceDecimals;
        (latestPriceInt, priceDecimals) = _getLatestPrice(token);
        uint256 latestPrice = uint256(latestPriceInt);

        uint8 tokenDecimals = IERC20Metadata(token).decimals();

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
            config.priceFeed,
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
            config.priceFeed,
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
            tokenPriceAggregator != address(0)
        );

        // (uint80 roundID, int256 price, uint startedAt, uint timeStamp, uint80 answeredInRound)
        (, int256 price, , , ) = AggregatorV3Interface(tokenPriceAggregator).latestRoundData();

        if (price <= 0) {
            revert("InvalidPrice");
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
            tokenPriceAggregator != address(0)
        );

        // (uint80 roundID, int256 price, uint startedAt, uint timeStamp, uint80 answeredInRound)
        (, int256 price, , , ) = AggregatorV3Interface(tokenPriceAggregator).latestRoundData();

        if (price <= 0) {
            revert("InvalidPrice");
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

        ) = AggregatorV3Interface(priceFeeds[token].priceFeed).latestRoundData();

        address fallbackPriceFeedAddr = fallbackPriceFeeds[token].priceFeed;

        if (fallbackPriceFeedAddr == address(0)) {
            if (price <= 0) {
                revert("InvalidPrice");
            } else if (lastUpdatedTimestamp > block.timestamp + DEFAULT_MAX_DATA_TIMESTAMP_AHEAD_SECONDS) {
                revert("InvalidUpdateTimestamp");
            } else if (
                priceFeeds[token].refreshRateThreshold == 0 ||
                (lastUpdatedTimestamp > block.timestamp) ||
                (block.timestamp - lastUpdatedTimestamp) <= priceFeeds[token].refreshRateThreshold
            ) {
                return (price, AggregatorV3Interface(priceFeeds[token].priceFeed).decimals()); // Use primary price feed if there is no fallback price feed and update within refresh rate.
            } else {
                revert("PricesStale"); // Price is stale if outside of refresh rate.
            }
        }
        if (fallbackPriceFeedAddr != address(0)) {
            if (
                price > 0 && lastUpdatedTimestamp <= block.timestamp + DEFAULT_MAX_DATA_TIMESTAMP_AHEAD_SECONDS &&
                ((lastUpdatedTimestamp > block.timestamp) ||
                 (block.timestamp - lastUpdatedTimestamp) <= priceFeeds[token].refreshRateThreshold)
            ) {
                return (price, AggregatorV3Interface(priceFeeds[token].priceFeed).decimals()); // Return primary price feed if it is not stale
            }

            (
                ,
                int256 fallbackPrice,
                ,
                uint256 fallbackLastUpdatedTimestamp,

            ) = AggregatorV3Interface(fallbackPriceFeedAddr).latestRoundData();

            if (fallbackPrice <= 0) {
                revert("InvalidPrice");
            } else if (fallbackLastUpdatedTimestamp > block.timestamp + DEFAULT_MAX_DATA_TIMESTAMP_AHEAD_SECONDS) {
                revert("InvalidUpdateTimestamp");
            } else if (
                fallbackPriceFeeds[token].refreshRateThreshold == 0 ||
                (fallbackLastUpdatedTimestamp > block.timestamp) ||
                (block.timestamp - fallbackLastUpdatedTimestamp) <= fallbackPriceFeeds[token].refreshRateThreshold
            ) {
                return (fallbackPrice, AggregatorV3Interface(fallbackPriceFeedAddr).decimals()); // Use fallback price feed if primary price feed unavailable
            } else {
                revert("PricesStale");
            }
        }
    }


    // ========================================================================
    // = Upgrades =============================================================
    // ========================================================================

    // solhint-disable no-empty-blocks
    /// @dev required override by the OpenZeppelin UUPS module
    function _authorizeUpgrade(
        address
    ) internal view override onlyRole(DEVOPS_ROLE) {}
    // solhint-enable no-empty-blocks
}