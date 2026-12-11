// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.13;

interface AggregatorV3Interface {
    function decimals() external view returns (uint8);
    function latestRoundData() external view returns (uint80 roundId, int256 answer, uint256 startedAt, uint256 updatedAt, uint80 answeredInRound);
}

@program_id("TwoBaseFeeds11111111111111111111111")
contract TwoBaseFeeds {
    address feed1;
    address feed2;
    uint256 public targetDecimals = 18;
    uint256 public feedsTotalDecimals;

    @payer(payer)
    constructor(address _feed1, address _feed2) {
        feed1 = _feed1;
        feed2 = _feed2;

        AggregatorV3Interface agg1 = AggregatorV3Interface(_feed1);
        AggregatorV3Interface agg2 = AggregatorV3Interface(_feed2);
        feedsTotalDecimals = uint256(agg1.decimals()) + uint256(agg2.decimals());
    }

    function getPrice() public view returns (uint256) {
        uint256 _price = price(feed1) * price(feed2);

        if (feedsTotalDecimals > targetDecimals) {
            _price = _price / (10 ** (feedsTotalDecimals - targetDecimals));
        } else if (targetDecimals > feedsTotalDecimals) {
            _price = _price * (10 ** (targetDecimals - feedsTotalDecimals));
        }

        return _price;
    }

    function price(address feed) public view returns (uint256) {
        AggregatorV3Interface agg = AggregatorV3Interface(feed);
        (, int256 answer,,,) = agg.latestRoundData();
        require(answer >= 0, "amount should be positive");

        return uint256(answer);
    }
}