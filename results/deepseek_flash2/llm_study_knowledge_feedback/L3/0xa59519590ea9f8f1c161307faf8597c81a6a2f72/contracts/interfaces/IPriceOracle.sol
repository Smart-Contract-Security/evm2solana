// SPDX-License-Identifier: MIT

interface IPriceOracle {
    function getLatestPrice() external view returns (uint64 nav1e18);
}