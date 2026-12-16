import "solana";

struct PoolKey {
    address currency0;
    address currency1;
    uint24 fee;
    int24 tickSpacing;
    address hooks;
}

@program_id("UniswapV4PositionManager11111111111111111111111")
interface IUniswapV4PositionManager {
    @account(payer)
    @account(writable, signer)
    function mint(
        PoolKey memory poolKey,
        int24 tickLower,
        int24 tickUpper,
        uint64 liquidity,
        address recipient
    ) external returns (uint64 tokenId);
}

@program_id("DBCCurveProgram111111111111111111111111111111111")
contract DBCCurve {
    address public tokenAddress;
    address public devAddress;
    
    uint64 public constant FUNDING_CAP = 2_500_000_000;
    uint64 public constant BUY_FEE_PERCENT = 1;  
    uint64 public constant SELL_FEE_PERCENT = 4; 
    
    uint64 public constant MAX_CURVE_TOKENS = 200_000_000 * 1_000_000_000; 
    uint64 public constant VIRTUAL_ETH_RESERVE = 1_000_000_000; 
    uint64 public constant VIRTUAL_TOKEN_RESERVE = 1_000_000_000 * 1_000_000_000;
    
    uint64 public tokenReserve;
    uint64 public totalEthCollected;
    bool public isMigrated;
    bool public isInitialized;
    bool private _entered;

    event CurveInitialized();
    event TokensBought(address buyer, uint64 ethSpent, uint64 tokensReceived);
    event TokensSold(address seller, uint64 tokensSpent, uint64 ethReceived);
    event MigratedToUniswapV4(uint64 ethAmount, uint64 tokenAmount);

    modifier nonReentrant() {
        require(!_entered);
        _entered = true;
        _;
        _entered = false;
    }

    @payer(payer)
    @space(256)
    constructor(address _devAddress, address payer) {
        devAddress = _devAddress;
        isMigrated = false;
        isInitialized = false;
    }

    @mutableSigner(signer)
    function initializeCurve(address _tokenAddress, address signer) external {
        require(signer == devAddress);
        require(!isInitialized);
        
        tokenAddress = _tokenAddress;
        
        tokenReserve = MAX_CURVE_TOKENS;
        isInitialized = true;
        emit CurveInitialized();
    }

    function getEthToBuyTokens(uint64 tokenAmount) public view returns (uint64) {
        require(tokenAmount < tokenReserve);
        
        uint64 currentEthReserve = VIRTUAL_ETH_RESERVE + totalEthCollected;
        uint64 currentTokenReserve = VIRTUAL_TOKEN_RESERVE - (MAX_CURVE_TOKENS - tokenReserve);
        
        uint64 baseEthCost = (currentEthReserve * tokenAmount) / (currentTokenReserve - tokenAmount);
        uint64 fee = (baseEthCost * BUY_FEE_PERCENT) / 100;
        
        return baseEthCost + fee;
    }

    function getEthFromSellTokens(uint64 tokenAmount) public view returns (uint64) {
        uint64 currentEthReserve = VIRTUAL_ETH_RESERVE + totalEthCollected;
        uint64 currentTokenReserve = VIRTUAL_TOKEN_RESERVE - (MAX_CURVE_TOKENS - tokenReserve);
        
        uint64 baseEthOut = (currentEthReserve * tokenAmount) / (currentTokenReserve + tokenAmount);
        uint64 fee = (baseEthOut * SELL_FEE_PERCENT) / 100;
        
        return baseEthOut - fee;
    }

    function getTokensOutForEth(uint64 ethAmount) public view returns (uint64) {
        uint64 currentEthReserve = VIRTUAL_ETH_RESERVE + totalEthCollected;
        uint64 currentTokenReserve = VIRTUAL_TOKEN_RESERVE - (MAX_CURVE_TOKENS - tokenReserve);
        
        return (currentTokenReserve * ethAmount) / (currentEthReserve + ethAmount);
    }

    @mutableSigner(buyer)
    @mutableAccount(dev)
    @mutableAccount(dataAccount)
    function buy(uint64 amount, address buyer, address dev, AccountInfo dataAccount) external nonReentrant {
        require(isInitialized);
        require(!isMigrated);
        require(amount > 0);

        uint64 fee = (amount * BUY_FEE_PERCENT) / 100;
        uint64 netEth = amount - fee;

        uint64 ethToCurve = netEth;
        uint64 refundEth = 0;

        if (totalEthCollected + netEth > FUNDING_CAP) {
            ethToCurve = FUNDING_CAP - totalEthCollected;
            refundEth = netEth - ethToCurve;
        }

        uint64 tokensToBuyer = getTokensOutForEth(ethToCurve);
        require(tokensToBuyer > 0 && tokensToBuyer <= tokenReserve);
        
        totalEthCollected += ethToCurve;
        tokenReserve -= tokensToBuyer;

        emit TokensBought(buyer, ethToCurve, tokensToBuyer);

        if (totalEthCollected >= FUNDING_CAP) {
            _migrateToUniswapV4(dataAccount);
        }
    }

    @mutableSigner(seller)
    @mutableAccount(dev)
    @mutableAccount(dataAccount)
    function sell(uint64 tokenAmount, address seller, address dev, AccountInfo dataAccount) external nonReentrant {
        require(isInitialized);
        require(!isMigrated);
        require(tokenAmount > 0);

        uint64 currentEthReserve = VIRTUAL_ETH_RESERVE + totalEthCollected;
        uint64 currentTokenReserve = VIRTUAL_TOKEN_RESERVE - (MAX_CURVE_TOKENS - tokenReserve);
        
        uint64 ethOut = (currentEthReserve * tokenAmount) / (currentTokenReserve + tokenAmount);
        
        uint64 fee = (ethOut * SELL_FEE_PERCENT) / 100;
        uint64 netEth = ethOut - fee;

        totalEthCollected -= ethOut;
        tokenReserve += tokenAmount;

        emit TokensSold(seller, tokenAmount, netEth);
    }

    function _migrateToUniswapV4(AccountInfo dataAccount) internal {
        isMigrated = true;

        uint64 ethForLP = dataAccount.lamports; 
        uint64 tokenForLP = 0;

        emit MigratedToUniswapV4(ethForLP, tokenForLP);
    }
}