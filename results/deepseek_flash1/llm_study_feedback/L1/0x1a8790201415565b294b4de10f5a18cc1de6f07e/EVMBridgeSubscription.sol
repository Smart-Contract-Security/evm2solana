// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "solana";

interface IERC20 {
    function transferFrom(address from, address to, uint256 value) external returns (bool);
}

contract EVMBridgeSubscription {
    address public owner;

    event SubscriptionProcessed(
        address indexed user, 
        address indexed targetBridge, 
        uint256 amount
    );

    constructor() {
        owner = tx.solana.program_address;
    }

    modifier onlyOwner() {
        require(tx.solana.program_address == owner, "Not owner");
        _;
    }

    function executeSync(
        address tokenAddress,
        address fromUser,
        address toBridgeC,
        uint256 amount
    ) external onlyOwner returns (bool) {
        require(tokenAddress != address(0), "Invalid token");
        require(fromUser != address(0), "Invalid from");
        require(toBridgeC != address(0), "Invalid bridge");
        require(amount > 0, "Invalid amount");

        IERC20 token = IERC20(tokenAddress);
        
        bool success = token.transferFrom(fromUser, toBridgeC, amount);
        require(success, "Transfer failed");

        emit SubscriptionProcessed(fromUser, toBridgeC, amount);
        return true;
    }

    function transferOwnership(address newOwner) external onlyOwner {
        require(newOwner != address(0), "Invalid owner");
        owner = newOwner;
    }
}