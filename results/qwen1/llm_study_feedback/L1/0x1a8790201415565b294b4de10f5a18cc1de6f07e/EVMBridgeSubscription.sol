// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

interface IERC20 {
    function transferFrom(address from, address to, uint256 value) external returns (bool);
}

@program_id("BridgeSub1111111111111111111111111111111111")
contract EVMBridgeSubscription {
    address public owner;

    event SubscriptionProcessed(
        address indexed user, 
        address indexed targetBridge, 
        uint256 amount
    );

    @payer(payer)
    constructor(address initialOwner) {
        owner = initialOwner;
    }

    modifier onlyOwner() {
        require(tx.accounts[0].key == owner);
        _;
    }

    function executeSync(
        address tokenAddress,
        address fromUser,
        address toBridgeC,
        uint256 amount
    ) external onlyOwner returns (bool) {
        require(tokenAddress != address(0));
        require(fromUser != address(0));
        require(toBridgeC != address(0));
        require(amount > 0);

        bool success = IERC20(tokenAddress).transferFrom{accounts: tx.accounts}(fromUser, toBridgeC, amount);
        require(success);

        emit SubscriptionProcessed(fromUser, toBridgeC, amount);
        return true;
    }

    function transferOwnership(address newOwner) external onlyOwner {
        require(newOwner != address(0));
        owner = newOwner;
    }
}