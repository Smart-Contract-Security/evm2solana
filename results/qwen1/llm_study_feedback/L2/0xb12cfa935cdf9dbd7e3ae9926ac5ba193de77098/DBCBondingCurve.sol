@program_id("DBCcurve11111111111111111111111111111111111")
contract DBCCurve {
    @payer(payer)
    constructor(address _devAddress, address payer) {
        devAddress = _devAddress;
        isMigrated = false;
        isInitialized = false;
        tokenReserve = MAX_CURVE_TOKENS;
    }

    address public devAddress;
    address public tokenAddress;

    uint256 public constant FUNDING_CAP = 2.5 ether;
    uint256 public constant BUY_FEE_PERCENT = 1;
    uint256 public constant SELL_FEE_PERCENT = 4;

    uint256 public constant MAX_CURVE_TOKENS = 200_000_000 * 10**18;
    uint256 public constant VIRTUAL_ETH_RESERVE = 1 ether;
    uint256 public constant VIRTUAL_TOKEN_RESERVE = 1_000_000_000 * 10**18;

    uint256 public tokenReserve;
    uint256 public totalEthCollected;
    bool public isMigrated;
    bool public isInitialized;

    event CurveInitialized();
    event TokensBought(address indexed buyer, uint256 ethSpent, uint256 tokensReceived);
    event TokensSold(address indexed seller, uint256 tokensSpent, uint256 ethReceived);
    event MigratedToUniswapV4(uint256 ethAmount, uint256 tokenAmount);

    function initializeCurve(address _tokenAddress, address caller) external {
        require(caller == devAddress);
        require(!isInitialized);

        tokenAddress = _tokenAddress;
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

    function buy(uint64 msgValue, address sender, AccountInfo devAccount, AccountInfo senderAccount, AccountInfo contractAccount) external {
        require(isInitialized);
        require(!isMigrated);
        require(msgValue > 0);

        uint256 fee = (msgValue * BUY_FEE_PERCENT) / 100;
        uint256 netEth = msgValue - fee;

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

        devAccount.lamports += fee;
        contractAccount.lamports -= fee;

        if (refundEth > 0) {
            senderAccount.lamports += refundEth;
            contractAccount.lamports -= refundEth;
        }

        emit TokensBought(sender, ethToCurve, tokensToBuyer);

        if (totalEthCollected >= FUNDING_CAP) {
            _migrateToUniswapV4(contractAccount);
        }
    }

    function sell(uint256 tokenAmount, address sender, AccountInfo senderAccount, AccountInfo devAccount, AccountInfo contractAccount) external {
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

        senderAccount.lamports += netEth;
        contractAccount.lamports -= netEth;

        devAccount.lamports += fee;
        contractAccount.lamports -= fee;

        emit TokensSold(sender, tokenAmount, netEth);
    }

    function _migrateToUniswapV4(AccountInfo contractAccount) internal {
        isMigrated = true;

        uint256 ethForLP = contractAccount.lamports;
        uint256 tokenForLP = 0;

        emit MigratedToUniswapV4(ethForLP, tokenForLP);
    }
}