// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "solana";

/**
 * @dev Interface of the ERC20 standard token to query balances and trigger transfers.
 */
interface IERC20 {
    function totalSupply() external view returns (uint256);
    function balanceOf(address account) external view returns (uint256);
    function transfer(address to, uint256 amount) external returns (bool);
    function allowance(address owner, address spender) external view returns (uint256);
    function transferFrom(address from, address to, uint256 amount) external returns (bool);
}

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
        owner = tx.signer;
        tokenAddress = _tokenAddress;
    }
    
    modifier onlyOwner() {
        require(tx.signer == owner);
        _;
    }
    
    /**
     * @dev Claim daily allocation of FCFA currency on-chain.
     * @param amount The requested amount in raw token base units.
     */
    function claim(uint256 amount) external {
        require(amount >= minClaim && amount <= maxClaim);
        require(block.timestamp >= lastClaimTimestamp[tx.signer] + cooldownPeriod);
        
        // Check faucet balance via token program
        address tokenProgram = address(0xTokenkegQfeZyiNwAJbNbGKPFXCWuBvf9Ss623VQ5DA);
        address faucetAccount = address(this);
        uint256 balance = getTokenBalance(tokenProgram, faucetAccount, tokenAddress);
        require(balance >= amount);
        
        lastClaimTimestamp[tx.signer] = block.timestamp;
        
        // Transfer tokens from faucet to claimant
        require(transferTokens(tokenProgram, faucetAccount, tx.signer, tokenAddress, amount));
        
        emit ClaimsIssued(tx.signer, amount, block.timestamp);
    }
    
    /**
     * @dev Update limits safely.
     */
    function updateLimits(uint256 _minClaim, uint256 _maxClaim, uint256 _cooldown) external onlyOwner {
        require(_minClaim <= _maxClaim);
        minClaim = _minClaim;
        maxClaim = _maxClaim;
        cooldownPeriod = _cooldown;
        emit LimitsUpdated(_minClaim, _maxClaim, _cooldown);
    }
    
    /**
     * @dev Update token smart contract address.
     */
    function setTokenAddress(address _newTokenAddress) external onlyOwner {
        require(_newTokenAddress != address(0));
        tokenAddress = _newTokenAddress;
    }

    /**
     * @dev Re-claim ownership of standard reserves.
     */
    function reclaimFaucetFunds(uint256 amount) external onlyOwner {
        address tokenProgram = address(0xTokenkegQfeZyiNwAJbNbGKPFXCWuBvf9Ss623VQ5DA);
        address faucetAccount = address(this);
        uint256 bal = getTokenBalance(tokenProgram, faucetAccount, tokenAddress);
        require(bal >= amount);
        
        require(transferTokens(tokenProgram, faucetAccount, owner, tokenAddress, amount));
        emit OwnerWithdrawn(owner, amount);
    }

    // Helper function to get token balance
    function getTokenBalance(address tokenProgram, address account, address mint) internal view returns (uint256) {
        // Find the associated token account
        address tokenAccount = findAssociatedTokenAddress(account, mint);
        // Query balance from token program
        bytes memory data = abi.encodeWithSelector(bytes4(keccak256("balanceOf(address)")), tokenAccount);
        (bool success, bytes memory result) = tokenProgram.staticcall(data);
        require(success);
        return abi.decode(result, (uint256));
    }

    // Helper function to transfer tokens
    function transferTokens(address tokenProgram, address from, address to, address mint, uint256 amount) internal returns (bool) {
        address fromTokenAccount = findAssociatedTokenAddress(from, mint);
        address toTokenAccount = findAssociatedTokenAddress(to, mint);
        
        // Perform transfer via token program
        bytes memory data = abi.encodeWithSelector(
            bytes4(keccak256("transfer(address,address,uint256)")),
            fromTokenAccount,
            toTokenAccount,
            amount
        );
        (bool success, ) = tokenProgram.call(data);
        return success;
    }

    // Helper to find associated token address
    function findAssociatedTokenAddress(address wallet, address mint) internal pure returns (address) {
        // PDA derivation for associated token account
        bytes32 seed1 = keccak256(abi.encodePacked(wallet, mint));
        bytes32 seed2 = keccak256(abi.encodePacked(seed1, bytes("associated-token-account")));
        return address(uint160(uint256(seed2)));
    }
}