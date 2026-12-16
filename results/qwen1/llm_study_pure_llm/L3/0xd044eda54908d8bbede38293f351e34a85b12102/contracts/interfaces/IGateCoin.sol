// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

interface IGateCoin {
    function spinReward(address wallet) external pure returns (uint256);
    function balanceOf(address wallet) external view returns (uint256);
}