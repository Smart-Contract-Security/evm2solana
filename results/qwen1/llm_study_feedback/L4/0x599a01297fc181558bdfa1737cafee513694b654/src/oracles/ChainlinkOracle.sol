// SPDX-License-Identifier: BSD-3-Clause
pragma solidity 0.8.19;

interface AggregatorV3Interface {
    function decimals() external view returns (uint8);
    function latestRoundData() external view returns (uint80 roundId, int256 answer, uint256 startedAt, uint256 updatedAt, uint80 answeredInRound);
}

interface MToken {
    function symbol() external view returns (string memory);
}

interface MErc20 {
    function underlying() external view returns (address);
}

interface EIP20Interface {
    function decimals() external view returns (uint8);
    function symbol() external view returns (string memory);
}

abstract contract PriceOracle {
    function getUnderlyingPrice(address mToken) public virtual view returns (uint256);
}

@program_id("Chain1ink0rac1e1111111111111111111111111")
contract ChainlinkOracle is PriceOracle {

    address public admin;

    bytes32 public nativeToken;

    mapping(address => uint256) internal prices;

    mapping(bytes32 => address) internal feeds;

    event PricePosted(
        address asset,
        uint256 previousPriceMantissa,
        uint256 requestedPriceMantissa,
        uint256 newPriceMantissa
    );

    event NewAdmin(address oldAdmin, address newAdmin);

    event FeedSet(address feed, string symbol);

    @payer(payer)
    constructor(string memory _nativeToken) {
        admin = tx.accounts[0].key;
        nativeToken = keccak256(abi.encodePacked(_nativeToken));
    }

    modifier onlyAdmin() {
        require(tx.accounts[0].key == admin);
        _;
    }

    function getUnderlyingPrice(
        address mTokenAddr
    ) public view override returns (uint256) {
        string memory symbol = MToken(mTokenAddr).symbol();
        if (keccak256(abi.encodePacked(symbol)) == nativeToken) {
            return getChainlinkPrice(getFeed(symbol));
        } else {
            return getPrice(mTokenAddr);
        }
    }

    function getPrice(address mTokenAddr) internal view returns (uint256 price) {
        address tokenAddr = MErc20(mTokenAddr).underlying();
        EIP20Interface token = EIP20Interface(tokenAddr);

        if (prices[tokenAddr] != 0) {
            price = prices[tokenAddr];
        } else {
            price = getChainlinkPrice(getFeed(token.symbol()));
        }

        uint256 decimalDelta = 18 - uint256(token.decimals());
        if (decimalDelta > 0) {
            return price * (10 ** decimalDelta);
        } else {
            return price;
        }
    }

    function getChainlinkPrice(
        address feedAddr
    ) internal view returns (uint256) {
        AggregatorV3Interface feed = AggregatorV3Interface(feedAddr);
        (, int256 answer, , uint256 updatedAt, ) = feed.latestRoundData();
        require(answer > 0);
        require(updatedAt != 0);

        uint256 decimalDelta = 18 - uint256(feed.decimals());
        if (decimalDelta > 0) {
            return uint256(answer) * (10 ** decimalDelta);
        } else {
            return uint256(answer);
        }
    }

    function setUnderlyingPrice(
        address mTokenAddr,
        uint256 underlyingPriceMantissa
    ) external onlyAdmin {
        address asset = MErc20(mTokenAddr).underlying();
        emit PricePosted(
            asset,
            prices[asset],
            underlyingPriceMantissa,
            underlyingPriceMantissa
        );
        prices[asset] = underlyingPriceMantissa;
    }

    function setDirectPrice(address asset, uint256 price) external onlyAdmin {
        emit PricePosted(asset, prices[asset], price, price);
        prices[asset] = price;
    }

    function setFeed(string calldata symbol, address feed) external onlyAdmin {
        require(feed != address(0) && feed != address(this));
        emit FeedSet(feed, symbol);
        feeds[keccak256(abi.encodePacked(symbol))] = feed;
    }

    function getFeed(
        string memory symbol
    ) public view returns (address) {
        return feeds[keccak256(abi.encodePacked(symbol))];
    }

    function assetPrices(address asset) external view returns (uint256) {
        return prices[asset];
    }

    function setAdmin(address newAdmin) external onlyAdmin {
        address oldAdmin = admin;
        admin = newAdmin;

        emit NewAdmin(oldAdmin, newAdmin);
    }
}