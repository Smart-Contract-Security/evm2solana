// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

@program_id("TFLOBuyback11111111111111111111111111111111")
interface ITFLOBuyback {
    @payer(payer)
    function buyAndBurn(uint128 minOut) external payable;
}