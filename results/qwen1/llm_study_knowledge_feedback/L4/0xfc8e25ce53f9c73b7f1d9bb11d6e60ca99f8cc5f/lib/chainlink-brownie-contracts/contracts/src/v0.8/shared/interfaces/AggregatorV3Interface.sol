// SPDX-License-Identifier: MIT

interface AggregatorV3Interface {
  function decimals() external view returns (uint8);

  function description() external view returns (string memory);

  function version() external view returns (uint64);

  function getRoundData(
    uint80 _roundId
  ) external view returns (uint80 roundId, int64 answer, uint64 startedAt, uint64 updatedAt, uint80 answeredInRound);

  function latestRoundData()
    external
    view
    returns (uint80 roundId, int64 answer, uint64 startedAt, uint64 updatedAt, uint80 answeredInRound);
}