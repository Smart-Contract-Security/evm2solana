contract DunaldoToken {
    uint16 public constant BPS_DENOMINATOR = 10_000;

    struct TaxConfig {
        uint16 initialBuyTaxBps;
        uint16 finalBuyTaxBps;
        uint16 initialSellTaxBps;
        uint16 finalSellTaxBps;
        uint32 taxSwitchoverBlocks;
        uint16 maxTaxBps;
    }

    struct LimitConfig {
        bool limitsEnabled;
        uint64 maxWalletAmount;
    }

    struct ClogConfig {
        bool autoSwapEnabled;
        uint64 maxSwapAmount;
        uint32 minBlocksBetweenSwaps;
    }

    struct LaunchTokenConfig {
        string name;
        string symbol;
        uint8 decimals_;
        uint64 totalSupply;
        uint64 poolTokenAmount;
        address taxWallet;
        address uniswapV2Router;
        TaxConfig tax;
        LimitConfig limits;
        ClogConfig clog;
    }

    string public name;
    string public symbol;
    uint8 private TOKEN_DECIMALS;
    uint64 public totalSupply;
    mapping(address => uint64) private _balances;
    mapping(address => mapping(address => uint64)) private _allowances;

    address public UNISWAP_V2_ROUTER;
    uint64 public POOL_TOKEN_AMOUNT;
    uint16 public MAX_TAX_BPS;
    uint32 public TAX_SWITCHOVER_BLOCKS;

    address public owner;
    address public uniswapV2Pair;
    address public taxWallet;

    uint16 public initialBuyTaxBps;
    uint16 public finalBuyTaxBps;
    uint16 public initialSellTaxBps;
    uint16 public finalSellTaxBps;

    bool public tradingActive;
    bool public launchTaxesFinalized;
    bool public limitsEnabled;
    bool public swapEnabled;
    bool public taxesAndLimitsRemoved;
    bool private swapping;

    uint32 public tradingActiveBlock;
    uint32 public minBlocksBetweenSwaps;
    uint32 public lastSwapBlock;

    uint64 public maxWalletAmount;
    uint64 public maxSwapAmount;

    mapping(address => bool) public isExcludedFromFees;
    mapping(address => bool) public isExcludedFromLimits;
    mapping(address => bool) public automatedMarketMakerPairs;

    event Transfer(address from, address to, uint64 value);
    event Approval(address owner, address spender, uint64 value);
    event OwnershipTransferred(address indexed previousOwner, address indexed newOwner);
    event PairCreated(address pair);
    event TradingOpened(
        address pair,
        uint64 tokenAmount,
        uint64 ethAmount,
        uint64 liquidity,
        uint32 tradingActiveBlock
    );
    event LaunchTaxesFinalized(uint16 initialBuyTaxBps, uint16 initialSellTaxBps);
    event TaxesUpdated(
        uint16 initialBuyTaxBps,
        uint16 finalBuyTaxBps,
        uint16 initialSellTaxBps,
        uint16 finalSellTaxBps
    );
    event LimitsRemoved();
    event TaxesAndLimitsRemoved();
    event SwapEnabledSet(bool enabled);
    event TaxWalletUpdated(address taxWallet);
    event TaxTokensSwapped(uint64 tokensSold);
    event RecoveredERC20(address token, address to, uint64 amount);

    @payer(payer)
    @space(4096)
    constructor(LaunchTokenConfig memory config, address payer) {
        name = config.name;
        symbol = config.symbol;
        TOKEN_DECIMALS = config.decimals_;
        POOL_TOKEN_AMOUNT = config.poolTokenAmount;
        taxWallet = config.taxWallet;
        UNISWAP_V2_ROUTER = config.uniswapV2Router;
        owner = payer;

        initialBuyTaxBps = config.tax.initialBuyTaxBps;
        finalBuyTaxBps = config.tax.finalBuyTaxBps;
        initialSellTaxBps = config.tax.initialSellTaxBps;
        finalSellTaxBps = config.tax.finalSellTaxBps;
        MAX_TAX_BPS = config.tax.maxTaxBps;
        TAX_SWITCHOVER_BLOCKS = config.tax.taxSwitchoverBlocks;

        limitsEnabled = config.limits.limitsEnabled;
        maxWalletAmount = config.limits.maxWalletAmount;

        swapEnabled = config.clog.autoSwapEnabled;
        maxSwapAmount = config.clog.maxSwapAmount;
        minBlocksBetweenSwaps = config.clog.minBlocksBetweenSwaps;
        launchTaxesFinalized = config.tax.initialBuyTaxBps != 0 || config.tax.initialSellTaxBps != 0;

        _setFeeExcluded(payer, true);
        _setFeeExcluded(tx.accounts.dataAccount.key, true);
        _setFeeExcluded(config.taxWallet, true);
        _setFeeExcluded(config.uniswapV2Router, true);

        _setLimitExcluded(payer, true);
        _setLimitExcluded(tx.accounts.dataAccount.key, true);
        _setLimitExcluded(config.taxWallet, true);
        _setLimitExcluded(config.uniswapV2Router, true);
        _setLimitExcluded(address(0xdead), true);

        _mint(tx.accounts.dataAccount.key, config.poolTokenAmount);
        uint64 retainedSupply = config.totalSupply - config.poolTokenAmount;
        if (retainedSupply != 0) {
            _mint(payer, retainedSupply);
        }
        totalSupply = config.totalSupply;
    }

    modifier onlyOwner() {
        require(tx.accounts.payer.key == owner, "Not owner");
        _;
    }

    modifier onlyTaxWallet() {
        require(tx.accounts.payer.key == taxWallet, "Not tax wallet");
        _;
    }

    function decimals() public view returns (uint8) {
        return TOKEN_DECIMALS;
    }

    function balanceOf(address account) public view returns (uint64) {
        return _balances[account];
    }

    function allowance(address _owner, address spender) public view returns (uint64) {
        return _allowances[_owner][spender];
    }

    function transfer(address to, uint64 amount) public returns (bool) {
        _update(tx.accounts.payer.key, to, amount);
        return true;
    }

    function approve(address spender, uint64 amount) public returns (bool) {
        _allowances[tx.accounts.payer.key][spender] = amount;
        emit Approval(tx.accounts.payer.key, spender, amount);
        return true;
    }

    function transferFrom(address from, address to, uint64 amount) public returns (bool) {
        uint64 currentAllowance = _allowances[from][tx.accounts.payer.key];
        require(currentAllowance >= amount, "Insufficient allowance");
        _allowances[from][tx.accounts.payer.key] = currentAllowance - amount;
        _update(from, to, amount);
        return true;
    }

    function burn(uint64 amount) public {
        _burn(tx.accounts.payer.key, amount);
    }

    function burnFrom(address account, uint64 amount) public {
        uint64 currentAllowance = _allowances[account][tx.accounts.payer.key];
        require(currentAllowance >= amount, "Insufficient allowance");
        _allowances[account][tx.accounts.payer.key] = currentAllowance - amount;
        _burn(account, amount);
    }

    function createPair() external onlyOwner returns (address pair) {
        require(!tradingActive, "Trading already active");
        pair = address(0);
        uniswapV2Pair = pair;
        automatedMarketMakerPairs[pair] = true;
        _setLimitExcluded(pair, true);
        emit PairCreated(pair);
    }

    function openTrading(
        uint64 tokenAmount,
        uint64 amountTokenMin,
        uint64 amountEthMin,
        address lpRecipient
    ) external onlyOwner {
        address pair = uniswapV2Pair;
        require(pair != address(0), "Pair not created");
        require(!tradingActive, "Trading already active");

        tradingActive = true;
        tradingActiveBlock = uint32(block.number);

        emit TradingOpened(pair, tokenAmount, 0, 0, tradingActiveBlock);
    }

    function finalizeLaunchTaxes(uint16 newInitialBuyTaxBps, uint16 newInitialSellTaxBps)
        external
        onlyOwner
    {
        require(tradingActive, "Trading not active");
        require(!launchTaxesFinalized, "Already set");
        require(initialBuyTaxBps == 0 && initialSellTaxBps == 0, "Already set");
        require(newInitialBuyTaxBps <= MAX_TAX_BPS && newInitialSellTaxBps <= MAX_TAX_BPS, "Invalid tax");

        initialBuyTaxBps = newInitialBuyTaxBps;
        initialSellTaxBps = newInitialSellTaxBps;
        launchTaxesFinalized = true;

        emit LaunchTaxesFinalized(newInitialBuyTaxBps, newInitialSellTaxBps);
    }

    function setTaxes(
        uint16 newInitialBuyTaxBps,
        uint16 newFinalBuyTaxBps,
        uint16 newInitialSellTaxBps,
        uint16 newFinalSellTaxBps
    ) external onlyTaxWallet {
        require(!taxesAndLimitsRemoved, "Taxes and limits already removed");
        require(launchTaxesFinalized, "Trading not open");
        require(
            newInitialBuyTaxBps <= MAX_TAX_BPS && newFinalBuyTaxBps <= MAX_TAX_BPS
                && newInitialSellTaxBps <= MAX_TAX_BPS && newFinalSellTaxBps <= MAX_TAX_BPS,
            "Invalid tax"
        );

        initialBuyTaxBps = newInitialBuyTaxBps;
        finalBuyTaxBps = newFinalBuyTaxBps;
        initialSellTaxBps = newInitialSellTaxBps;
        finalSellTaxBps = newFinalSellTaxBps;

        emit TaxesUpdated(
            newInitialBuyTaxBps, newFinalBuyTaxBps, newInitialSellTaxBps, newFinalSellTaxBps
        );
    }

    function setTaxWallet(address newTaxWallet) external onlyTaxWallet {
        require(newTaxWallet != address(0), "Invalid recipient");
        address oldTaxWallet = taxWallet;
        taxWallet = newTaxWallet;
        _clearRoleExclusionIfUnused(oldTaxWallet);
        _setFeeExcluded(taxWallet, true);
        _setLimitExcluded(taxWallet, true);
        emit TaxWalletUpdated(taxWallet);
    }

    function removeLimits() external onlyTaxWallet {
        require(limitsEnabled, "Limits already removed");
        limitsEnabled = false;
        emit LimitsRemoved();
    }

    function removeTaxesAndLimits() external onlyTaxWallet {
        taxesAndLimitsRemoved = true;
        limitsEnabled = false;
        swapEnabled = false;
        initialBuyTaxBps = 0;
        finalBuyTaxBps = 0;
        initialSellTaxBps = 0;
        finalSellTaxBps = 0;
        emit TaxesAndLimitsRemoved();
    }

    function setSwapEnabled(bool enabled) external onlyTaxWallet {
        require(!taxesAndLimitsRemoved, "Taxes and limits already removed");
        swapEnabled = enabled;
        emit SwapEnabledSet(enabled);
    }

    function manualSwap(uint64 tokenAmount, uint64 minOut) external onlyTaxWallet {
        _swapTaxTokens(tokenAmount, minOut);
    }

    function recoverERC20(address token, uint64 amount, address to) external onlyTaxWallet {
        require(token != address(0) && to != address(0) && amount != 0, "Invalid amount");
        require(token != tx.accounts.dataAccount.key || to == taxWallet, "Invalid recipient");
        emit RecoveredERC20(token, to, amount);
    }

    function renounceOwnership() public onlyOwner {
        emit OwnershipTransferred(owner, address(0));
        owner = address(0);
    }

    function transferOwnership(address newOwner) public onlyOwner {
        require(newOwner != address(0), "New owner is zero");
        emit OwnershipTransferred(owner, newOwner);
        owner = newOwner;
    }

    function _update(address from, address to, uint64 amount) internal {
        if (from == address(0)) {
            _balances[to] += amount;
            emit Transfer(address(0), to, amount);
            return;
        }
        if (to == address(0)) {
            require(_balances[from] >= amount, "Insufficient balance");
            _balances[from] -= amount;
            emit Transfer(from, address(0), amount);
            return;
        }

        if (swapping) {
            require(_balances[from] >= amount, "Insufficient balance");
            _balances[from] -= amount;
            _balances[to] += amount;
            emit Transfer(from, to, amount);
            return;
        }

        if (!tradingActive && !isExcludedFromFees[from] && !isExcludedFromFees[to]) {
            revert("Unauthorized transfer before trading");
        }

        if (taxesAndLimitsRemoved) {
            require(_balances[from] >= amount, "Insufficient balance");
            _balances[from] -= amount;
            _balances[to] += amount;
            emit Transfer(from, to, amount);
            return;
        }

        bool isBuy = automatedMarketMakerPairs[from];
        bool isSell = automatedMarketMakerPairs[to];
        bool takeFee = tradingActive && !isExcludedFromFees[from] && !isExcludedFromFees[to];
        uint64 feeAmount = takeFee ? _feeAmount(amount, isBuy, isSell) : 0;
        uint64 transferAmount = amount - feeAmount;

        _enforceLimits(from, to, amount, transferAmount, isBuy, isSell);

        if (_shouldAutoSwap(from, isSell)) {
            uint64 contractBal = _balances[tx.accounts.dataAccount.key];
            uint64 swapAmt = _min(_min(contractBal, maxSwapAmount), amount);
            _swapTaxTokens(swapAmt, 0);
        }

        require(_balances[from] >= amount, "Insufficient balance");
        _balances[from] -= amount;
        if (feeAmount > 0) {
            _balances[tx.accounts.dataAccount.key] += feeAmount;
            emit Transfer(from, tx.accounts.dataAccount.key, feeAmount);
        }
        _balances[to] += transferAmount;
        emit Transfer(from, to, transferAmount);
    }

    function _mint(address account, uint64 amount) internal {
        _balances[account] += amount;
        totalSupply += amount;
        emit Transfer(address(0), account, amount);
    }

    function _burn(address account, uint64 amount) internal {
        require(_balances[account] >= amount, "Insufficient balance");
        _balances[account] -= amount;
        totalSupply -= amount;
        emit Transfer(account, address(0), amount);
    }

    function _feeAmount(uint64 amount, bool isBuy, bool isSell) private view returns (uint64) {
        uint16 taxBps;
        if (isBuy) {
            taxBps = _currentBuyTaxBps();
        } else if (isSell) {
            taxBps = _currentSellTaxBps();
        }
        return taxBps == 0 ? 0 : uint64((uint128(amount) * taxBps) / BPS_DENOMINATOR);
    }

    function _currentBuyTaxBps() private view returns (uint16) {
        return _initialTaxPeriodActive() ? initialBuyTaxBps : finalBuyTaxBps;
    }

    function _currentSellTaxBps() private view returns (uint16) {
        return _initialTaxPeriodActive() ? initialSellTaxBps : finalSellTaxBps;
    }

    function _initialTaxPeriodActive() private view returns (bool) {
        return tradingActive && block.number < uint64(tradingActiveBlock) + TAX_SWITCHOVER_BLOCKS;
    }

    function _enforceLimits(
        address from,
        address to,
        uint64,
        uint64 transferAmount,
        bool isBuy,
        bool isSell
    ) private view {
        if (!limitsEnabled) return;

        if (isBuy && !isExcludedFromLimits[to]) {
            if (maxWalletAmount != 0 && _balances[to] + transferAmount > maxWalletAmount) {
                revert("Invalid amount");
            }
            return;
        }

        if (isSell && !isExcludedFromLimits[from]) {
            return;
        }

        if (!isBuy && !isSell && !isExcludedFromLimits[to]) {
            if (maxWalletAmount != 0 && _balances[to] + transferAmount > maxWalletAmount) {
                revert("Invalid amount");
            }
        }
    }

    function _shouldAutoSwap(address from, bool isSell) private view returns (bool) {
        if (!isSell || from == tx.accounts.dataAccount.key || isExcludedFromFees[from]) return false;
        if (!swapEnabled || maxSwapAmount == 0) return false;
        if (_balances[tx.accounts.dataAccount.key] / 2 < maxSwapAmount) return false;
        return block.number >= uint64(lastSwapBlock) + minBlocksBetweenSwaps;
    }

    function _swapTaxTokens(uint64 tokenAmount, uint64 minOut) private {
        require(tokenAmount != 0 && tokenAmount <= _balances[tx.accounts.dataAccount.key], "Invalid amount");
        require(!swapping, "Swap in progress");
        swapping = true;
        swapping = false;
        lastSwapBlock = uint32(block.number);
        emit TaxTokensSwapped(tokenAmount);
    }

    function _setFeeExcluded(address account, bool excluded) private {
        isExcludedFromFees[account] = excluded;
    }

    function _setLimitExcluded(address account, bool excluded) private {
        isExcludedFromLimits[account] = excluded;
    }

    function _clearRoleExclusionIfUnused(address account) private {
        if (
            account == owner || account == tx.accounts.dataAccount.key || account == taxWallet
                || account == UNISWAP_V2_ROUTER || account == uniswapV2Pair
        ) {
            return;
        }
        _setFeeExcluded(account, false);
        _setLimitExcluded(account, false);
    }

    function _min(uint64 a, uint64 b) private pure returns (uint64) {
        return a < b ? a : b;
    }
}