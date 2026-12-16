// SPDX-License-Identifier: MIT
pragma solidity 0.8.28;

interface IERC20 {
    function totalSupply() external view returns (uint256);
    function balanceOf(address account) external view returns (uint256);
    function transfer(address to, uint256 amount) external returns (bool);
    function allowance(address owner, address spender) external view returns (uint256);
    function approve(address spender, uint256 amount) external returns (bool);
    function transferFrom(address from, address to, uint256 amount) external returns (bool);
}

interface ISwapRouter {
    function swapExactEthForToken(
        address token,
        bytes calldata commands,
        bytes[] calldata inputs,
        uint256 minOut
    ) external payable returns (uint256 out);

    function swapExactTokenForEth(
        address token,
        uint256 amountIn,
        bytes calldata commands,
        bytes[] calldata inputs,
        uint256 minOut
    ) external returns (uint256 out);
}

interface ITFLOBuyback {
    function buyAndBurn(uint128 minOut) external payable;
}

library BasisLedger {
    struct Tranche {
        uint256 amount;
        uint256 ethSpent;
        bool sold;
    }

    function pushTranche(
        Tranche[] storage arr,
        address token,
        uint256 amount,
        uint256 ethSpent
    ) internal {
        arr.push(Tranche({amount: amount, ethSpent: ethSpent, sold: false}));
    }
}

@program_id("Treasury11111111111111111111111111111111")
contract Treasury {
    using BasisLedger for BasisLedger.Tranche[];

    @payer(payer)
    @account(is_signer=true, is_writable=false)
    AccountInfo owner_account;

    @account(is_signer=false, is_writable=true)
    AccountInfo treasury;

    address public owner;
    address public trader;

    address public swapRouter;
    address public buyback;

    uint256 public constant MAX_BUY_THRESHOLD = 10 ether;
    uint16  public constant MAX_SELL_GAIN_BPS = 5000;
    uint8   public constant MAX_ELIGIBLE_TOKENS = 50;
    uint8   public constant PER_BUY_CAP_MULTIPLIER = 2;

    mapping(address => BasisLedger.Tranche[]) public _tranches;
    address[] public eligibleTokens;
    mapping(address => bool) public isEligible;
    uint256 public nextBuyIndex;
    uint256 public buyThreshold;
    uint16  public sellGainBps;

    bool private _reentrancyGuardEntered;

    event Bought(address indexed winner, uint256 indexed idx, uint256 ethSpent, uint256 tokenOut);
    event Sold(
        address indexed token,
        uint256 indexed trancheIndex,
        uint256 amount,
        uint256 ethReceived,
        uint256 realizedGainBps
    );
    event EligibleAdded(address indexed token);
    event EligibleRemoved(address indexed token);
    event BuyThresholdSet(uint256 newValue);
    event SellGainBpsSet(uint16 newValue);
    event TraderSet(address indexed oldTrader, address indexed newTrader);

    function _onlyOwner() internal view {
        require(owner_account.is_signer, "Unauthorized");
        require(owner_account.key == owner, "Unauthorized");
    }

    function _nonReentrantEnter() internal {
        require(!_reentrancyGuardEntered, "ReentrancyError");
        _reentrancyGuardEntered = true;
    }

    function _nonReentrantExit() internal {
        _reentrancyGuardEntered = false;
    }

    @payer(payer)
    constructor(
        address payer,
        address swapRouter_,
        address buyback_,
        uint256 defaultBuyThreshold,
        uint16 defaultSellGainBps
    ) {
        require(defaultBuyThreshold <= MAX_BUY_THRESHOLD, "BuyThresholdOutOfBounds");
        require(defaultSellGainBps <= MAX_SELL_GAIN_BPS, "SellGainBpsOutOfBounds");

        owner = owner_account.key;
        swapRouter = swapRouter_;
        buyback = buyback_;
        buyThreshold = defaultBuyThreshold;
        sellGainBps = defaultSellGainBps;
    }

    function setBuyThreshold(uint256 value) external {
        _onlyOwner();
        require(value <= MAX_BUY_THRESHOLD, "BuyThresholdOutOfBounds");
        buyThreshold = value;
        emit BuyThresholdSet(value);
    }

    function setSellGainBps(uint16 value) external {
        _onlyOwner();
        require(value <= MAX_SELL_GAIN_BPS, "SellGainBpsOutOfBounds");
        sellGainBps = value;
        emit SellGainBpsSet(value);
    }

    function setTrader(address newTrader) external {
        _onlyOwner();
        address old = trader;
        trader = newTrader;
        emit TraderSet(old, newTrader);
    }

    function addEligibleToken(address token) external {
        _onlyOwner();
        require(eligibleTokens.length < MAX_ELIGIBLE_TOKENS, "EligibleListFull");
        require(!isEligible[token], "AlreadyEligible");

        eligibleTokens.push(token);
        isEligible[token] = true;

        IERC20(token).approve(swapRouter, type(uint256).max);

        emit EligibleAdded(token);
    }

    function removeEligibleToken(address token) external {
        _onlyOwner();
        require(isEligible[token], "NotEligible");

        uint256 len = eligibleTokens.length;
        for (uint256 i = 0; i < len; ) {
            if (eligibleTokens[i] == token) {
                if (i != len - 1) {
                    eligibleTokens[i] = eligibleTokens[len - 1];
                }
                eligibleTokens.pop();
                break;
            }
            unchecked { ++i; }
        }

        isEligible[token] = false;

        emit EligibleRemoved(token);
    }

    function _requireOwnerOrTrader() internal view {
        require(owner_account.is_signer, "NotOwnerOrTrader");
        require(owner_account.key == owner || owner_account.key == trader, "NotOwnerOrTrader");
    }

    function triggerBuy(
        bytes calldata commands,
        bytes[] calldata inputs,
        uint256 minOut
    ) external {
        _nonReentrantEnter();
        _requireOwnerOrTrader();
        uint256 balance = treasury.lamports;
        require(balance >= buyThreshold, "InsufficientTreasuryBalance");

        uint256 len = eligibleTokens.length;
        require(len > 0, "NoEligibleTokens");

        uint256 idx = nextBuyIndex % len;
        address winner = eligibleTokens[idx];

        unchecked { nextBuyIndex = nextBuyIndex + 1; }

        uint256 ethToSpend = balance < buyThreshold * PER_BUY_CAP_MULTIPLIER
            ? balance
            : buyThreshold * PER_BUY_CAP_MULTIPLIER;

        uint256 out = ISwapRouter(swapRouter).swapExactEthForToken{value: ethToSpend}(
            winner,
            commands,
            inputs,
            minOut
        );

        _tranches[winner].pushTranche(winner, out, ethToSpend);
        emit Bought(winner, idx, ethToSpend, out);
        _nonReentrantExit();
    }

    function executeSell(
        address token,
        uint256 trancheIndex,
        bytes calldata commands,
        bytes[] calldata inputs,
        uint256 minOutSell,
        uint128 minOutBuyback
    ) external {
        _nonReentrantEnter();
        _requireOwnerOrTrader();
        BasisLedger.Tranche[] storage arr = _tranches[token];
        require(trancheIndex < arr.length, "TrancheOutOfRange");
        BasisLedger.Tranche storage t = arr[trancheIndex];
        require(!t.sold, "TrancheAlreadySold");

        uint256 ethReceived = ISwapRouter(swapRouter).swapExactTokenForEth(
            token,
            t.amount,
            commands,
            inputs,
            minOutSell
        );

        uint256 realized = ethReceived <= t.ethSpent
            ? 0
            : ((ethReceived - t.ethSpent) * 10_000) / t.ethSpent;
        require(realized >= sellGainBps, "RealizedGainBelowFloor");

        t.sold = true;

        ITFLOBuyback(buyback).buyAndBurn{value: ethReceived}(minOutBuyback);

        emit Sold(token, trancheIndex, t.amount, ethReceived, realized);
        _nonReentrantExit();
    }

    function eligibleTokensLength() external view returns (uint256) {
        return eligibleTokens.length;
    }

    function getEligibleTokens() external view returns (address[] memory) {
        return eligibleTokens;
    }

    function getTranches(address token) external view returns (BasisLedger.Tranche[] memory) {
        return _tranches[token];
    }

    function previewNextBuyTarget() external view returns (address) {
        uint256 len = eligibleTokens.length;
        require(len > 0, "NoEligibleTokens");
        return eligibleTokens[nextBuyIndex % len];
    }
}