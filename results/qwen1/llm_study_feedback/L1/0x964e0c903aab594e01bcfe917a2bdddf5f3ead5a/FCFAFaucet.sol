// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

interface IERC20 {
    function totalSupply() external view returns (uint256);
    function balanceOf(address account) external view returns (uint256);
    function transfer(address to, uint256 amount) external returns (bool);
    function allowance(address tokenOwner, address spender) external view returns (uint256);
    function transferFrom(address from, address to, uint256 amount) external returns (bool);
}

@program_id("FCFAFaucet111111111111111111111111111111111")
contract FCFAFaucet {
    address public owner;
    address public tokenAddress;
    uint256 public minClaim;
    uint256 public maxClaim;
    uint256 public cooldownPeriod;
    mapping(address => uint256) public lastClaimTimestamp;

    event ClaimsIssued(address indexed payee, uint256 amount, uint256 timestamp);
    event LimitsUpdated(uint256 newMinClaim, uint256 newMaxClaim, uint256 newCooldownPeriod);
    event OwnerWithdrawn(address indexed contractOwner, uint256 amount);

    @payer(payer)
    constructor(address _tokenAddress, address payer) {
        owner = tx.accounts[payer].key;
        tokenAddress = _tokenAddress;
        minClaim = 50000;
        maxClaim = 100000;
        cooldownPeriod = 24 hours;
    }

    function requireOwner() internal view {
        require(tx.accounts[0].key == owner, "Authorization denied: sender is not owner");
    }

    @mutableSigner(claimAccount)
    function claim(address claimAccount, uint256 amount) external {
        require(amount >= minClaim && amount <= maxClaim, "Limit transgression: amount must align with rules");
        require(block.timestamp >= lastClaimTimestamp[claimAccount] + cooldownPeriod, "Rate limit transgression: 24h cooldown is active");
        require(IERC20(tokenAddress).balanceOf(address(this)) >= amount, "Insufficiency: faucet reservoir is dry");

        lastClaimTimestamp[claimAccount] = block.timestamp;
        require(IERC20(tokenAddress).transfer(tx.accounts[0].key, amount), "EVM Transaction Error: transfer failed");

        emit ClaimsIssued(tx.accounts[0].key, amount, block.timestamp);
    }

    function updateLimits(uint256 _minClaim, uint256 _maxClaim, uint256 _cooldown) external {
        requireOwner();
        require(_minClaim <= _maxClaim, "Logic error: minClaim exceeds maxClaim");
        minClaim = _minClaim;
        maxClaim = _maxClaim;
        cooldownPeriod = _cooldown;
        emit LimitsUpdated(_minClaim, _maxClaim, _cooldown);
    }

    function setTokenAddress(address _newTokenAddress) external {
        requireOwner();
        require(_newTokenAddress != address(0), "Zero address provided");
        tokenAddress = _newTokenAddress;
    }

    function reclaimFaucetFunds(uint256 amount) external {
        requireOwner();
        uint256 bal = IERC20(tokenAddress).balanceOf(address(this));
        require(bal >= amount, "Faucet holds insufficient reserves");
        require(IERC20(tokenAddress).transfer(owner, amount), "Transfer failed");
        emit OwnerWithdrawn(owner, amount);
    }
}