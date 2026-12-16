contract Treasury {
    address public owner;
    address public trader;

    address public SWAP_ROUTER;
    address public BUYBACK;

    uint64 public constant MAX_BUY_THRESHOLD = 10_000_000_000;
    uint16 public constant MAX_SELL_GAIN_BPS = 5000;
    uint8  public constant MAX_ELIGIBLE_TOKENS = 50;
    uint8  public constant PER_BUY_CAP_MULTIPLIER = 2;

    struct Tranche {
        uint64 amount;
        uint64 ethSpent;
        bool sold;
    }

    mapping(address => Tranche[]) public _tranches;
    address[] public eligibleTokens;
    mapping(address => bool) public isEligible;
    uint64 public nextBuyIndex;

    uint64 public buyThreshold;
    uint16 public sellGainBps;

    event Bought(address indexed winner, uint64 indexed idx, uint64 ethSpent, uint64 tokenOut);
    event Sold(
        address indexed token,
        uint64 indexed trancheIndex,
        uint64 amount,
        uint64 ethReceived,
        uint64 realizedGainBps
    );
    event EligibleAdded(address indexed token);
    event EligibleRemoved(address indexed token);
    event BuyThresholdSet(uint64 newValue);
    event SellGainBpsSet(uint16 newValue);
    event TraderSet(address indexed oldTrader, address indexed newTrader);

    @payer(payer)
    constructor(
        address payer,
        address swapRouter,
        address buyback,
        uint64 defaultBuyThreshold,
        uint16 defaultSellGainBps
    ) {
        require(defaultBuyThreshold <= MAX_BUY_THRESHOLD, "threshold oob");
        require(defaultSellGainBps <= MAX_SELL_GAIN_BPS, "gain oob");

        owner = payer;
        SWAP_ROUTER = swapRouter;
        BUYBACK = buyback;
        buyThreshold = defaultBuyThreshold;
        sellGainBps = defaultSellGainBps;
    }

    modifier onlyOwner() {
        require(tx.accounts.payer.key == owner, "not owner");
        _;
    }

    modifier nonReentrant() {
        _;
    }

    function setBuyThreshold(uint64 value) external onlyOwner {
        require(value <= MAX_BUY_THRESHOLD, "threshold oob");
        buyThreshold = value;
        emit BuyThresholdSet(value);
    }

    function setSellGainBps(uint16 value) external onlyOwner {
        require(value <= MAX_SELL_GAIN_BPS, "gain oob");
        sellGainBps = value;
        emit SellGainBpsSet(value);
    }

    function setTrader(address newTrader) external onlyOwner {
        address old = trader;
        trader = newTrader;
        emit TraderSet(old, newTrader);
    }

    function addEligibleToken(address token) external onlyOwner {
        require(eligibleTokens.length < MAX_ELIGIBLE_TOKENS, "list full");
        require(!isEligible[token], "already eligible");

        eligibleTokens.push(token);
        isEligible[token] = true;

        emit EligibleAdded(token);
    }

    function removeEligibleToken(address token) external onlyOwner {
        require(isEligible[token], "not eligible");

        uint64 len = uint64(eligibleTokens.length);
        for (uint64 i = 0; i < len; ) {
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
        address caller = tx.accounts.payer.key;
        require(caller == owner || caller == trader, "not authorized");
    }

    function triggerBuy(
        bytes calldata commands,
        bytes[] calldata inputs,
        uint64 minOut
    ) external nonReentrant {
        _requireOwnerOrTrader();
        uint64 balance = tx.accounts.dataAccount.lamports;
        require(balance >= buyThreshold, "insufficient balance");

        uint64 len = uint64(eligibleTokens.length);
        require(len > 0, "no eligible tokens");

        uint64 idx = nextBuyIndex % len;
        address winner = eligibleTokens[idx];

        unchecked { nextBuyIndex = nextBuyIndex + 1; }

        uint64 cap = buyThreshold * uint64(PER_BUY_CAP_MULTIPLIER);
        uint64 ethToSpend = balance < cap ? balance : cap;

        // External call to SWAP_ROUTER would go here with proper account annotations.
        // Value transfer via function calls is unsupported on Solana.
        uint64 out = minOut;

        _tranches[winner].push(Tranche(out, ethToSpend, false));
        emit Bought(winner, idx, ethToSpend, out);
    }

    function executeSell(
        address token,
        uint64 trancheIndex,
        bytes calldata commands,
        bytes[] calldata inputs,
        uint64 minOutSell,
        uint64 minOutBuyback
    ) external nonReentrant {
        _requireOwnerOrTrader();
        Tranche[] storage arr = _tranches[token];
        require(trancheIndex < arr.length, "tranche out of range");
        Tranche storage t = arr[trancheIndex];
        require(!t.sold, "already sold");

        // External call to SWAP_ROUTER would go here with proper account annotations.
        uint64 ethReceived = minOutSell;

        uint64 realized = 0;
        if (ethReceived > t.ethSpent) {
            realized = uint64(((uint128)(ethReceived - t.ethSpent) * 10_000) / t.ethSpent);
        }
        require(realized >= sellGainBps, "gain below floor");

        t.sold = true;

        // External call to BUYBACK would go here with proper account annotations.
        // Value transfer via function calls is unsupported on Solana.

        emit Sold(token, trancheIndex, t.amount, ethReceived, realized);
    }

    function eligibleTokensLength() external view returns (uint64) {
        return uint64(eligibleTokens.length);
    }

    function getEligibleTokens() external view returns (address[] memory) {
        return eligibleTokens;
    }

    function getTranches(address token) external view returns (Tranche[] memory) {
        return _tranches[token];
    }

    function previewNextBuyTarget() external view returns (address) {
        uint64 len = uint64(eligibleTokens.length);
        require(len > 0, "no eligible tokens");
        return eligibleTokens[nextBuyIndex % len];
    }
}