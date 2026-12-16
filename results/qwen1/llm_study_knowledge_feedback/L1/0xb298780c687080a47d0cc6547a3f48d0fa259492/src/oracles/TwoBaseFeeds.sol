import "solana";

@program_id("TwoBaseFeeds1111111111111111111111111111111")
contract TwoBaseFeeds {
    address feed1;
    address feed2;
    uint64 public targetDecimals = 18;
    uint64 public feedsTotalDecimals;

    @payer(payer)
    @space(256)
    constructor(address _feed1, address _feed2) {
        feed1 = _feed1;
        feed2 = _feed2;

        AggregatorV3Interface f1 = new AggregatorV3Interface{address: _feed1}();
        AggregatorV3Interface f2 = new AggregatorV3Interface{address: _feed2}();
        feedsTotalDecimals = uint64(f1.decimals()) + uint64(f2.decimals());
    }

    /// @account feed1_account
    /// @account feed2_account
    function getPrice() public view returns (uint64) {
        uint64 _price = price(feed1) * price(feed2);

        if (feedsTotalDecimals > targetDecimals) {
            _price = _price / uint64(10 ** (feedsTotalDecimals - targetDecimals));
        } else if (targetDecimals > feedsTotalDecimals) {
            _price = _price * uint64(10 ** (targetDecimals - feedsTotalDecimals));
        }

        return _price;
    }

    function price(address feed) public view returns (uint64) {
        AggregatorV3Interface agg = new AggregatorV3Interface{address: feed}();
        (, int64 answer,,,) = agg.latestRoundData();
        require(answer >= 0);

        return uint64(answer);
    }
}

@program_id("AggV3Int11111111111111111111111111111111111")
interface AggregatorV3Interface {
    function decimals() external view returns (uint8);
    function latestRoundData() external view returns (uint64 roundId, int64 answer, uint64 startedAt, uint64 updatedAt, uint64 answeredInRound);
}