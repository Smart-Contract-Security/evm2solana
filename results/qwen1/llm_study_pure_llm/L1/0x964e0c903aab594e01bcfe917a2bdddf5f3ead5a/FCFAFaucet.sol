// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

@program_id("FCFAFaucet111111111111111111111111111111111")
contract FCFAFaucet {
    address public owner;
    address public tokenInstance;

    uint256 public minClaim = 50000;
    uint256 public maxClaim = 100000;
    uint256 public cooldownPeriod = 24 hours;

    mapping(address => uint256) public lastClaimTimestamp;

    event ClaimsIssued(address indexed payee, uint256 amount, uint256 timestamp);
    event LimitsUpdated(uint256 minClaim, uint256 maxClaim, uint256 cooldownPeriod);
    event OwnerWithdrawn(address indexed owner, uint256 amount);

    @payer(payer)
    constructor(address _tokenAddress, address payer) {
        owner = msg.sender;
        tokenInstance = _tokenAddress;
    }

    modifier onlyOwner() {
        require(msg.sender == owner, "Authorization denied: sender is not owner");
        _;
    }

    function claim(uint256 amount) external {
        require(amount >= minClaim && amount <= maxClaim, "Limit transgression: amount must align with rules");
        require(block.timestamp >= lastClaimTimestamp[msg.sender] + cooldownPeriod, "Rate limit transgression: 24h cooldown is active");

        (bool successBal, bytes memory retBal) = tokenInstance.call(
            abi.encodeWithSignature("balanceOf(address)", address(this))
        );
        require(successBal, "Balance query failed");
        uint256 bal = abi.decode(retBal, (uint256));
        require(bal >= amount, "Insufficiency: faucet reservoir is dry");

        lastClaimTimestamp[msg.sender] = block.timestamp;

        (bool successTx, bytes memory retTx) = tokenInstance.call(
            abi.encodeWithSignature("transfer(address,uint256)", msg.sender, amount)
        );
        require(successTx, "Transaction Error: transfer call failed");
        bool txResult = abi.decode(retTx, (bool));
        require(txResult, "EVM Transaction Error: transfer failed");

        emit ClaimsIssued(msg.sender, amount, block.timestamp);
    }

    function updateLimits(uint256 _minClaim, uint256 _maxClaim, uint256 _cooldown) external onlyOwner {
        require(_minClaim <= _maxClaim, "Logic error: minClaim exceeds maxClaim");
        minClaim = _minClaim;
        maxClaim = _maxClaim;
        cooldownPeriod = _cooldown;
        emit LimitsUpdated(_minClaim, _maxClaim, _cooldown);
    }

    function setTokenAddress(address _newTokenAddress) external onlyOwner {
        require(_newTokenAddress != address(0), "Zero address provided");
        tokenInstance = _newTokenAddress;
    }

    function reclaimFaucetFunds(uint256 amount) external onlyOwner {
        (bool successBal, bytes memory retBal) = tokenInstance.call(
            abi.encodeWithSignature("balanceOf(address)", address(this))
        );
        require(successBal, "Balance query failed");
        uint256 bal = abi.decode(retBal, (uint256));
        require(bal >= amount, "Faucet holds insufficient reserves");

        (bool successTx, bytes memory retTx) = tokenInstance.call(
            abi.encodeWithSignature("transfer(address,uint256)", owner, amount)
        );
        require(successTx, "Transfer call failed");
        bool txResult = abi.decode(retTx, (bool));
        require(txResult, "Transfer failed");

        emit OwnerWithdrawn(owner, amount);
    }
}