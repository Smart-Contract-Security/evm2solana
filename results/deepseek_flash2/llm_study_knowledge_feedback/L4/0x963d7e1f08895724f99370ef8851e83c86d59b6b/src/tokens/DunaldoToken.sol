// SPDX-License-Identifier: MIT
pragma solidity ^0.8.30;

import "solana";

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
        uint256 maxWalletAmount;
    }

    struct ClogConfig {
        bool autoSwapEnabled;
        uint256 maxSwapAmount;
        uint32 minBlocksBetweenSwaps;
    }

    struct LaunchTokenConfig {
        string name;
        string symbol;
        uint8 decimals_;
        uint256 totalSupply;
        uint256 poolTokenAmount;
        address taxWallet;
        address uniswapV2Router;
        TaxConfig tax;
        LimitConfig limits;
        ClogConfig clog;
    }

    address public UNISWAP_V2_ROUTER;
    uint8 private TOKEN_DECIMALS;
    uint16 public MAX_TAX_BPS;
    uint32 public TAX_SWITCHOVER_BLOCKS;
    uint256 public POOL_TOKEN_AMOUNT;

    address public uniswapV2Pair;
    address public taxWallet;
    address public owner;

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

    uint256 public maxWalletAmount;
    uint256 public maxSwapAmount;

    mapping(address => bool) public isExcludedFromFees;
    mapping(address => bool) public isExcludedFromLimits;
    mapping(address => bool) public automatedMarketMakerPairs;

    mapping(address => uint256) private _balances;
    mapping(address => mapping(address => uint256)) private _allowances;
    uint256 private _totalSupply;
    string private _name;
    string private _symbol;

    event PairCreated(address indexed pair);
    event TradingOpened(
        address indexed pair,
        uint256 tokenAmount,
        uint256 ethAmount,
        uint256 liquidity,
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
    event TaxWalletUpdated(address indexed taxWallet);
    event TaxTokensSwapped(uint256 tokensSold);
    event RecoveredERC20(address indexed token, address indexed to, uint256 amount);

    constructor(LaunchTokenConfig memory config) {
        _name = config.name;
        _symbol = config.symbol;
        TOKEN_DECIMALS = config.decimals_;
        POOL_TOKEN_AMOUNT = config.poolTokenAmount;
        taxWallet = config.taxWallet;
        UNISWAP_V2_ROUTER = config.uniswapV2Router;
        owner = tx.accounts.dataAccount.key;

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

        _setFeeExcluded(owner, true);
        _setFeeExcluded(address(this), true);
        _setFeeExcluded(config.taxWallet, true);
        _setFeeExcluded(config.uniswapV2Router, true);

        _setLimitExcluded(owner, true);
        _setLimitExcluded(address(this), true);
        _setLimitExcluded(config.taxWallet, true);
        _setLimitExcluded(config.uniswapV2Router, true);
        _setLimitExcluded(address(0xdead), true);

        _mint(address(this), config.poolTokenAmount);
        uint256 retainedSupply = config.totalSupply - config.poolTokenAmount;
        if (retainedSupply != 0) {
            _mint(owner, retainedSupply);
        }
    }

    function name() public view returns (string memory) {
        return _name;
    }

    function symbol() public view returns (string memory) {
        return _symbol;
    }

    function decimals() public view returns (uint8) {
        return TOKEN_DECIMALS;
    }

    function totalSupply() public view returns (uint256) {
        return _totalSupply;
    }

    function balanceOf(address account) public view returns (uint256) {
        return _balances[account];
    }

    function allowance(address owner_, address spender) public view returns (uint256) {
        return _allowances[owner_][spender];
    }

    function approve(address spender, uint256 amount) public returns (bool) {
        _approve(tx.accounts.dataAccount.key, spender, amount);
        return true;
    }

    function transfer(address to, uint256 amount) public returns (bool) {
        _transfer(tx.accounts.dataAccount.key, to, amount);
        return true;
    }

    function transferFrom(address from, address to, uint256 amount) public returns (bool) {
        uint256 currentAllowance = _allowances[from][tx.accounts.dataAccount.key];
        require(currentAllowance >= amount, "ERC20: transfer amount exceeds allowance");
        _approve(from, tx.accounts.dataAccount.key, currentAllowance - amount);
        _transfer(from, to, amount);
        return true;
    }

    function createPair() external returns (address pair) {
        require(tx.accounts.dataAccount.key == owner, "Ownable: caller is not the owner");
        require(!tradingActive, "Trading already active");

        address factory = _getFactory();
        address weth = _getWETH();
        pair = _createPair(factory, address(this), weth);

        uniswapV2Pair = pair;
        automatedMarketMakerPairs[pair] = true;
        _setLimitExcluded(pair, true);

        emit PairCreated(pair);
    }

    function openTrading(
        uint256 tokenAmount,
        uint256 amountTokenMin,
        uint256 amountEthMin,
        address lpRecipient
    ) external payable {
        require(tx.accounts.dataAccount.key == owner, "Ownable: caller is not the owner");
        address pair = uniswapV2Pair;
        require(pair != address(0), "Pair not created");
        require(!tradingActive, "Trading already active");

        _approve(address(this), address(UNISWAP_V2_ROUTER), type(uint256).max);

        (uint256 amountToken, uint256 amountEth, uint256 liquidity) = _addLiquidityETH(
            address(this), tokenAmount, amountTokenMin, amountEthMin, lpRecipient
        );

        tradingActive = true;
        tradingActiveBlock = uint32(block.number);

        emit TradingOpened(pair, amountToken, amountEth, liquidity, tradingActiveBlock);
    }

    function finalizeLaunchTaxes(uint16 newInitialBuyTaxBps, uint16 newInitialSellTaxBps) external {
        require(tx.accounts.dataAccount.key == owner, "Ownable: caller is not the owner");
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
    ) external {
        require(tx.accounts.dataAccount.key == taxWallet, "Not tax wallet");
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

    function setTaxWallet(address newTaxWallet) external {
        require(tx.accounts.dataAccount.key == taxWallet, "Not tax wallet");
        require(newTaxWallet != address(0), "Invalid recipient");
        address oldTaxWallet = taxWallet;
        taxWallet = newTaxWallet;
        _clearRoleExclusionIfUnused(oldTaxWallet);
        _setFeeExcluded(taxWallet, true);
        _setLimitExcluded(taxWallet, true);
        emit TaxWalletUpdated(taxWallet);
    }

    function removeLimits() external {
        require(tx.accounts.dataAccount.key == taxWallet, "Not tax wallet");
        require(limitsEnabled, "Limits already removed");
        limitsEnabled = false;
        emit LimitsRemoved();
    }

    function removeTaxesAndLimits() external {
        require(tx.accounts.dataAccount.key == taxWallet, "Not tax wallet");
        taxesAndLimitsRemoved = true;
        limitsEnabled = false;
        swapEnabled = false;
        initialBuyTaxBps = 0;
        finalBuyTaxBps = 0;
        initialSellTaxBps = 0;
        finalSellTaxBps = 0;
        emit TaxesAndLimitsRemoved();
    }

    function setSwapEnabled(bool enabled) external {
        require(tx.accounts.dataAccount.key == taxWallet, "Not tax wallet");
        require(!taxesAndLimitsRemoved, "Taxes and limits already removed");
        swapEnabled = enabled;
        emit SwapEnabledSet(enabled);
    }

    function manualSwap(uint256 tokenAmount, uint256 minOut) external {
        require(tx.accounts.dataAccount.key == taxWallet, "Not tax wallet");
        _swapTaxTokens(tokenAmount, minOut);
    }

    function recoverERC20(address token, uint256 amount, address to) external {
        require(tx.accounts.dataAccount.key == taxWallet, "Not tax wallet");
        require(token != address(0) && to != address(0) && amount != 0, "Invalid amount");
        require(token != address(this) || to == taxWallet, "Invalid recipient");

        _transferToken(token, to, amount);
        emit RecoveredERC20(token, to, amount);
    }

    function _transfer(address from, address to, uint256 amount) internal {
        require(from != address(0), "ERC20: transfer from the zero address");
        require(to != address(0), "ERC20: transfer to the zero address");
        require(_balances[from] >= amount, "ERC20: transfer amount exceeds balance");

        _update(from, to, amount);
    }

    function _mint(address account, uint256 amount) internal {
        require(account != address(0), "ERC20: mint to the zero address");
        _totalSupply += amount;
        _balances[account] += amount;
    }

    function _burn(address account, uint256 amount) internal {
        require(account != address(0), "ERC20: burn from the zero address");
        require(_balances[account] >= amount, "ERC20: burn amount exceeds balance");
        _balances[account] -= amount;
        _totalSupply -= amount;
    }

    function _approve(address owner_, address spender, uint256 amount) internal {
        require(owner_ != address(0), "ERC20: approve from the zero address");
        require(spender != address(0), "ERC20: approve to the zero address");
        _allowances[owner_][spender] = amount;
    }

    function _update(address from, address to, uint256 amount) internal {
        if (from == address(0) || to == address(0)) {
            _transferTokens(from, to, amount);
            return;
        }

        if (swapping) {
            _transferTokens(from, to, amount);
            return;
        }

        if (!tradingActive && !isExcludedFromFees[from] && !isExcludedFromFees[to]) {
            revert("Unauthorized transfer before trading");
        }

        if (taxesAndLimitsRemoved) {
            _transferTokens(from, to, amount);
            return;
        }

        bool isBuy = automatedMarketMakerPairs[from];
        bool isSell = automatedMarketMakerPairs[to];
        bool takeFee = tradingActive && !isExcludedFromFees[from] && !isExcludedFromFees[to];
        uint256 feeAmount = takeFee ? _feeAmount(amount, isBuy, isSell) : 0;
        uint256 transferAmount = amount - feeAmount;

        _enforceLimits(from, to, amount, transferAmount, isBuy, isSell);

        if (_shouldAutoSwap(from, isSell)) {
            _swapTaxTokens(_min(_min(balanceOf(address(this)), maxSwapAmount), amount), 0);
        }

        if (feeAmount > 0) {
            _transferTokens(from, address(this), feeAmount);
        }
        _transferTokens(from, to, transferAmount);
    }

    function _transferTokens(address from, address to, uint256 amount) internal {
        _balances[from] -= amount;
        _balances[to] += amount;
    }

    function _feeAmount(uint256 amount, bool isBuy, bool isSell) private view returns (uint256) {
        uint16 taxBps = 0;
        if (isBuy) {
            taxBps = _currentBuyTaxBps();
        } else if (isSell) {
            taxBps = _currentSellTaxBps();
        }
        return taxBps == 0 ? 0 : (amount * taxBps) / BPS_DENOMINATOR;
    }

    function _currentBuyTaxBps() private view returns (uint16) {
        return _initialTaxPeriodActive() ? initialBuyTaxBps : finalBuyTaxBps;
    }

    function _currentSellTaxBps() private view returns (uint16) {
        return _initialTaxPeriodActive() ? initialSellTaxBps : finalSellTaxBps;
    }

    function _initialTaxPeriodActive() private view returns (bool) {
        return tradingActive && block.number < uint256(tradingActiveBlock) + TAX_SWITCHOVER_BLOCKS;
    }

    function _enforceLimits(
        address from,
        address to,
        uint256,
        uint256 transferAmount,
        bool isBuy,
        bool isSell
    ) private view {
        if (!limitsEnabled) return;

        if (isBuy && !isExcludedFromLimits[to]) {
            if (maxWalletAmount != 0 && balanceOf(to) + transferAmount > maxWalletAmount) {
                revert("Invalid amount");
            }
            return;
        }

        if (isSell && !isExcludedFromLimits[from]) {
            return;
        }

        if (!isBuy && !isSell && !isExcludedFromLimits[to]) {
            if (maxWalletAmount != 0 && balanceOf(to) + transferAmount > maxWalletAmount) {
                revert("Invalid amount");
            }
        }
    }

    function _shouldAutoSwap(address from, bool isSell) private view returns (bool) {
        if (!isSell || from == address(this) || isExcludedFromFees[from]) return false;
        if (!swapEnabled || maxSwapAmount == 0) return false;
        if (balanceOf(address(this)) / 2 < maxSwapAmount) return false;
        return block.number >= uint256(lastSwapBlock) + minBlocksBetweenSwaps;
    }

    function _swapTaxTokens(uint256 tokenAmount, uint256 minOut) private {
        require(tokenAmount != 0 && tokenAmount <= balanceOf(address(this)), "Invalid amount");
        require(!swapping, "Swap in progress");

        address[] memory path = new address[](2);
        path[0] = address(this);
        path[1] = _getWETH();

        swapping = true;
        _swapExactTokensForETHSupportingFeeOnTransferTokens(
            tokenAmount, minOut, path, taxWallet
        );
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
            account == owner || account == address(this) || account == taxWallet
                || account == address(UNISWAP_V2_ROUTER) || account == uniswapV2Pair
        ) {
            return;
        }
        _setFeeExcluded(account, false);
        _setLimitExcluded(account, false);
    }

    function _min(uint256 a, uint256 b) private pure returns (uint256) {
        return a < b ? a : b;
    }

    function _getFactory() private view returns (address) {
        // Placeholder for Uniswap V2 factory address
        return address(0);
    }

    function _getWETH() private view returns (address) {
        // Placeholder for WETH address
        return address(0);
    }

    function _createPair(address factory, address token, address weth) private returns (address) {
        // Placeholder for pair creation
        return address(0);
    }

    function _addLiquidityETH(
        address token,
        uint256 tokenAmount,
        uint256 amountTokenMin,
        uint256 amountEthMin,
        address lpRecipient
    ) private returns (uint256, uint256, uint256) {
        // Placeholder for liquidity addition
        return (0, 0, 0);
    }

    function _swapExactTokensForETHSupportingFeeOnTransferTokens(
        uint256 tokenAmount,
        uint256 minOut,
        address[] memory path,
        address recipient
    ) private {
        // Placeholder for token swap
    }

    function _transferToken(address token, address to, uint256 amount) private {
        // Placeholder for token transfer
    }
}