//SPDX-License-Identifier: CC-BY-NC-ND-4.0

interface ITermController {
}

/// @title ITermAuction Term Auction interface
interface ITermAuction {
    function auctionCancelledForWithdrawal() external view returns (bool);
    function controller() external view returns (address);
}