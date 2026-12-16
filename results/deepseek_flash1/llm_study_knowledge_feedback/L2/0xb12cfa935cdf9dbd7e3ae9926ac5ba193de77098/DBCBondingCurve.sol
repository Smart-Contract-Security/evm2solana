// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "solana";

struct PoolKey {
    address currency0;
    address currency1;
    uint24 fee;
    int24 tickSpacing;
    address hooks;
}

interface IUniswapV4PositionManager {
    function mint(
        PoolKey memory poolKey,
        int24 tickLower,
        int24 tickUpper,
        uint256 liquidity,
        address recipient
    ) external returns (uint256 tokenId);
}

contract DBCCurve {
    address public tokenAddress;
    address public devAddress;
    
    uint256 public constant FUNDING_CAP = 2500000000000000000;
    uint256 public constant BUY_FEE_PERCENT = 1;  
    uint256 public constant SELL_FEE_PERCENT = 4; 
    
    uint256 public constant MAX_CURVE_TOKENS = 200000000000000000000000000; 
    uint256 public constant VIRTUAL_ETH_RESERVE = 1000000000000000000; 
    uint256 public constant VIRTUAL_TOKEN_RESERVE = 1000000000000000000000000000000;
    
    uint256 public tokenReserve;
    uint256 public totalEthCollected;
    bool public isMigrated;
    bool public isInitialized;

    event CurveInitialized();
    event TokensBought(address indexed buyer, uint256 ethSpent, uint256 tokensReceived);
    event TokensSold(address indexed seller, uint256 tokensSpent, uint256 ethReceived);
    event MigratedToUniswapV4(uint256 ethAmount, uint256 tokenAmount);

    constructor(address _devAddress) {
        devAddress = _devAddress;
        isMigrated = false;
        isInitialized = false;
    }

    function initializeCurve(address _devSigner, address _tokenAddress) external {
        require(tx.accounts.dataAccount.key == devAddress);
        require(!isInitialized);
        
        tokenAddress = _tokenAddress;
        require(tx.accounts.tokenAccount.lamports >= MAX_CURVE_TOKENS);
        
        tokenReserve = MAX_CURVE_TOKENS;
        isInitialized = true;
        emit CurveInitialized();
    }

    function getEthToBuyTokens(uint256 tokenAmount) public view returns (uint256) {
        require(tokenAmount < tokenReserve);
        
        uint256 currentEthReserve = VIRTUAL_ETH_RESERVE + totalEthCollected;
        uint256 currentTokenReserve = VIRTUAL_TOKEN_RESERVE - (MAX_CURVE_TOKENS - tokenReserve);
        
        uint256 baseEthCost = (currentEthReserve * tokenAmount) / (currentTokenReserve - tokenAmount);
        uint256 fee = (baseEthCost * BUY_FEE_PERCENT) / 100;
        
        return baseEthCost + fee;
    }

    function getEthFromSellTokens(uint256 tokenAmount) public view returns (uint256) {
        uint256 currentEthReserve = VIRTUAL_ETH_RESERVE + totalEthCollected;
        uint256 currentTokenReserve = VIRTUAL_TOKEN_RESERVE - (MAX_CURVE_TOKENS - tokenReserve);
        
        uint256 baseEthOut = (currentEthReserve * tokenAmount) / (currentTokenReserve + tokenAmount);
        uint256 fee = (baseEthOut * SELL_FEE_PERCENT) / 100;
        
        return baseEthOut - fee;
    }

    function getTokensOutForEth(uint256 ethAmount) public view returns (uint256) {
        uint256 currentEthReserve = VIRTUAL_ETH_RESERVE + totalEthCollected;
        uint256 currentTokenReserve = VIRTUAL_TOKEN_RESERVE - (MAX_CURVE_TOKENS - tokenReserve);
        
        return (currentTokenReserve * ethAmount) / (currentEthReserve + ethAmount);
    }

    function buy(address buyer, address feeAccount, address refundAccount) external payable {
        require(isInitialized);
        require(!isMigrated);
        require(tx.accounts.dataAccount.lamports > 0);

        uint256 fee = (tx.accounts.dataAccount.lamports * BUY_FEE_PERCENT) / 100;
        uint256 netEth = tx.accounts.dataAccount.lamports - fee;

        uint256 ethToCurve = netEth;
        uint256 refundEth = 0;

        if (totalEthCollected + netEth > FUNDING_CAP) {
            ethToCurve = FUNDING_CAP - totalEthCollected;
            refundEth = netEth - ethToCurve;
        }

        uint256 tokensToBuyer = getTokensOutForEth(ethToCurve);
        require(tokensToBuyer > 0 && tokensToBuyer <= tokenReserve);
        
        totalEthCollected += ethToCurve;
        tokenReserve -= tokensToBuyer;

        emit TokensBought(buyer, ethToCurve, tokensToBuyer);

        if (totalEthCollected >= FUNDING_CAP) {
            _migrateToUniswapV4();
        }
    }

    function sell(address seller, address feeAccount, address ethAccount, uint256 tokenAmount) external {
        require(isInitialized);
        require(!isMigrated);
        require(tokenAmount > 0);

        uint256 currentEthReserve = VIRTUAL_ETH_RESERVE + totalEthCollected;
        uint256 currentTokenReserve = VIRTUAL_TOKEN_RESERVE - (MAX_CURVE_TOKENS - tokenReserve);
        
        uint256 ethOut = (currentEthReserve * tokenAmount) / (currentTokenReserve + tokenAmount);
        
        uint256 fee = (ethOut * SELL_FEE_PERCENT) / 100;
        uint256 netEth = ethOut - fee;

        totalEthCollected -= ethOut;
        tokenReserve += tokenAmount;

        emit TokensSold(seller, tokenAmount, netEth);
    }

    function _migrateToUniswapV4() internal {
        isMigrated = true;

        uint256 ethForLP = tx.accounts.dataAccount.lamports; 
        uint256 tokenForLP = tx.accounts.tokenAccount.lamports;

        emit MigratedToUniswapV4(ethForLP, tokenForLP);
    }
}