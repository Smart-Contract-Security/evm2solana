// SPDX-License-Identifier: BSD-3-Clause

import "./PriceOracle.sol";
import "../MErc20.sol";
import "../EIP20Interface.sol";
import "../SafeMath.sol";
import "./AggregatorV3Interface.sol";

/// @notice contract that stores all chainlink oracle addresses for each respective underlying asset
@program_id("Chain1inkOrac1eProgramIDXXXXXXXXXXXXXXXXXXXXX")
contract ChainlinkOracle is PriceOracle {
    /// @dev redundant as used with solidity 0.8.0,
    /// but used to not make code changes around math
    using SafeMath for uint64;

    /// @notice Administrator for this contract
    address public admin;

    /// @notice this is deprecated and will not be used
    bytes32 public nativeToken;

    /// @notice overridden prices for assets, not used if unset
    mapping(address => uint64) internal prices;

    /// @notice chainlink feeds for assets, maps the hash of a
    /// token symbol to the corresponding chainlink feed
    mapping(bytes32 => address) internal feeds;

    /// @notice emitted when a new price override by admin is posted
    event PricePosted(
        address asset,
        uint64 previousPriceMantissa,
        uint64 requestedPriceMantissa,
        uint64 newPriceMantissa
    );

    /// @notice emitted when a new admin is set
    event NewAdmin(address oldAdmin, address newAdmin);

    /// @notice emitted when a new feed is set
    event FeedSet(address feed, string symbol);

    /// @param _nativeToken The native token symbol, unused in this deployment so it can be anything
    @payer(payer)
    @space(1024)
    constructor(string memory _nativeToken) {
        admin = tx.accounts.payer.key;
        nativeToken = keccak256(abi.encodePacked(_nativeToken));
    }

    /// @notice Admin only modifier
    modifier onlyAdmin() {
        require(tx.accounts.payer.key == admin, "only admin may call");
        _;
    }

    /// @notice Get the underlying price of a listed mToken asset
    /// @param mToken The mToken to get the underlying price of
    /// @return The underlying asset price mantissa scaled by 1e18
    function getUnderlyingPrice(
        MToken mToken
    ) public view override returns (uint64) {
        string memory symbol = mToken.symbol();
        if (keccak256(abi.encodePacked(symbol)) == nativeToken) {
            /// @dev this branch should never get called as native tokens are not supported on this deployment
            return getChainlinkPrice(getFeed(symbol));
        } else {
            return getPrice(mToken);
        }
    }

    /// @notice Get the underlying price of a token
    /// @param mToken The mToken to get the underlying price of
    /// @return price The underlying asset price mantissa scaled by 1e18
    /// @dev if the admin sets the price override, this function will
    /// return that instead of the chainlink price
    function getPrice(MToken mToken) internal view returns (uint64) {
        EIP20Interface token = EIP20Interface(
            MErc20(address(mToken)).underlying()
        );

        uint64 price;
        if (prices[address(token)] != 0) {
            price = prices[address(token)];
        } else {
            price = getChainlinkPrice(getFeed(token.symbol()));
        }

        uint64 decimalDelta = uint64(18).sub(uint64(token.decimals()));
        // Ensure that we don't multiply the result by 0
        if (decimalDelta > 0) {
            return price.mul(uint64(10 ** decimalDelta));
        } else {
            return price;
        }
    }

    /// @notice Get the price of a token from Chainlink
    /// @param feedAddr The Chainlink feed address to get the price of
    /// @return The price of the asset from Chainlink scaled by 1e18
    function getChainlinkPrice(
        address feedAddr
    ) internal view returns (uint64) {
        AggregatorV3Interface feed = AggregatorV3Interface(feedAddr);
        (uint80 roundId, int64 answer, uint64 startedAt, uint64 updatedAt, uint80 answeredInRound) = feed.latestRoundData();
        require(answer > 0, "Chainlink price cannot be lower than 0");
        require(updatedAt != 0, "Round is in incompleted state");

        // Chainlink USD-denominated feeds store answers at 8 decimals
        uint64 decimalDelta = uint64(18).sub(feed.decimals());
        // Ensure that we don't multiply the result by 0
        if (decimalDelta > 0) {
            return uint64(answer).mul(uint64(10 ** decimalDelta));
        } else {
            return uint64(answer);
        }
    }

    /// @notice Set the price of an asset overriding the value returned from Chainlink
    /// @param mToken The mToken to set the price of
    /// @param underlyingPriceMantissa The price scaled by mantissa of the asset
    @account(payer, writable, signer)
    function setUnderlyingPrice(
        MToken mToken,
        uint64 underlyingPriceMantissa
    ) external onlyAdmin {
        address asset = address(MErc20(address(mToken)).underlying());
        emit PricePosted(
            asset,
            prices[asset],
            underlyingPriceMantissa,
            underlyingPriceMantissa
        );
        prices[asset] = underlyingPriceMantissa;
    }

    /// @notice Set the price of an asset overriding the value returned from Chainlink
    /// @param asset The asset to set the price of
    /// @param price The price scaled by 1e18 of the asset
    @account(payer, writable, signer)
    function setDirectPrice(address asset, uint64 price) external onlyAdmin {
        emit PricePosted(asset, prices[asset], price, price);
        prices[asset] = price;
    }

    /// @notice Set the chainlink feed for a given token symbol
    /// @param symbol The symbol of the mToken's underlying token to set the feed for
    /// if the underlying token has symbol of MKR, the symbol would be "MKR"
    /// @param feed The address of the chainlink feed
    @account(payer, writable, signer)
    function setFeed(string calldata symbol, address feed) external onlyAdmin {
        require(
            feed != address(0) && feed != tx.accounts.dataAccount.key,
            "invalid feed address"
        );
        emit FeedSet(feed, symbol);
        feeds[keccak256(abi.encodePacked(symbol))] = feed;
    }

    /// @notice Get the chainlink feed for a given token symbol
    /// @param symbol The symbol of the mToken's underlying token to get the feed for
    /// @return The address of the chainlink feed
    function getFeed(
        string memory symbol
    ) public view returns (address) {
        return feeds[keccak256(abi.encodePacked(symbol))];
    }

    /// @notice Get the price of an asset from the override config
    /// @param asset The asset to get the price of
    /// @return The price of the asset scaled by 1e18
    function assetPrices(address asset) external view returns (uint64) {
        return prices[asset];
    }

    /// @notice Set the admin address
    /// @param newAdmin The new admin address
    @account(payer, writable, signer)
    function setAdmin(address newAdmin) external onlyAdmin {
        address oldAdmin = admin;
        admin = newAdmin;

        emit NewAdmin(oldAdmin, newAdmin);
    }
}