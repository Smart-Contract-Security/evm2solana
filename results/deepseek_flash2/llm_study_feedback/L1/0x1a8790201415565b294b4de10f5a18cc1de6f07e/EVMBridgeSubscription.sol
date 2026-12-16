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
        owner = tx.solana.account(0).key;
    }

    modifier onlyOwner() {
        require(tx.solana.account(0).key == owner, "Not owner");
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
        require(amount > 0, "Amount must be positive");

        address tokenProgram = address(0);
        bool success = false;
        
        // Call transferFrom on the token program
        bytes memory data = abi.encodeWithSelector(
            bytes4(keccak256("transferFrom(address,address,uint256)")),
            fromUser,
            toBridgeC,
            amount
        );
        
        (success, ) = tokenAddress.call(data);
        require(success, "Transfer failed");

        emit SubscriptionProcessed(fromUser, toBridgeC, amount);
        return true;
    }

    function transferOwnership(address newOwner) external onlyOwner {
        require(newOwner != address(0), "Invalid owner");
        owner = newOwner;
    }
}