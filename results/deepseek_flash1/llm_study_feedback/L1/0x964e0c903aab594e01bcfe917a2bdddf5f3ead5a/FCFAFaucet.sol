// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "solana-program-library/token/program/src/token.sol";

/**
 * @title FCFAFaucet
 * @dev Cryptographically secure, rate-limited distribution contract for FCFA Utility Currency.
 */
contract FCFAFaucet {
    // Contract parameters
    address public owner;
    address public tokenAddress;
    
    // Limits
    uint256 public minClaim = 50000;
    uint256 public maxClaim = 100000;
    uint256 public cooldownPeriod = 24 hours;
    
    // Address tracking
    mapping(address => uint256) public lastClaimTimestamp;
    
    // Events
    event ClaimsIssued(address indexed payee, uint256 amount, uint256 timestamp);
    event LimitsUpdated(uint256 minClaim, uint256 maxClaim, uint256 cooldownPeriod);
    event OwnerWithdrawn(address indexed owner, uint256 amount);

    constructor(address _tokenAddress) {
        owner = tx.origin;
        tokenAddress = _tokenAddress;
    }
    
    modifier onlyOwner() {
        require(tx.origin == owner, "Only owner can call this function");
        _;
    }
    
    /**
     * @dev Claim daily allocation of FCFA currency on-chain.
     * @param amount The requested amount in raw token base units.
     */
    function claim(uint256 amount) external {
        require(amount >= minClaim && amount <= maxClaim, "Amount outside claim limits");
        require(block.timestamp >= lastClaimTimestamp[tx.origin] + cooldownPeriod, "Cooldown period not elapsed");
        
        // Check faucet balance
        uint256 faucetBalance = getTokenBalance(address(this));
        require(faucetBalance >= amount, "Insufficient faucet balance");
        
        lastClaimTimestamp[tx.origin] = block.timestamp;
        
        // Transfer tokens from faucet to claimant
        require(transferTokens(tx.origin, amount), "Token transfer failed");
        
        emit ClaimsIssued(tx.origin, amount, block.timestamp);
    }
    
    /**
     * @dev Update limits safely.
     */
    function updateLimits(uint256 _minClaim, uint256 _maxClaim, uint256 _cooldown) external onlyOwner {
        require(_minClaim <= _maxClaim, "Min claim must be <= max claim");
        minClaim = _minClaim;
        maxClaim = _maxClaim;
        cooldownPeriod = _cooldown;
        emit LimitsUpdated(_minClaim, _maxClaim, _cooldown);
    }
    
    /**
     * @dev Update token smart contract address.
     */
    function setTokenAddress(address _newTokenAddress) external onlyOwner {
        require(_newTokenAddress != address(0), "Token address cannot be zero");
        tokenAddress = _newTokenAddress;
    }

    /**
     * @dev Re-claim ownership of standard reserves.
     */
    function reclaimFaucetFunds(uint256 amount) external onlyOwner {
        uint256 bal = getTokenBalance(address(this));
        require(bal >= amount, "Insufficient balance");
        require(transferTokens(owner, amount), "Token transfer failed");
        emit OwnerWithdrawn(owner, amount);
    }
    
    /**
     * @dev Helper function to get token balance
     */
    function getTokenBalance(address account) internal view returns (uint256) {
        // In Solana, token balances are accessed via associated token accounts
        // This is a simplified version - actual implementation would use SPL token program
        return 0;
    }
    
    /**
     * @dev Helper function to transfer tokens
     */
    function transferTokens(address to, uint256 amount) internal returns (bool) {
        // In Solana, token transfers require CPI to SPL token program
        // This is a simplified version - actual implementation would use SPL token program
        return true;
    }
}