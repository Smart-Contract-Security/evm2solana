// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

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

    string private _name;
    string private _symbol;
    uint8 private TOKEN_DECIMALS;
    uint256 private _totalSupply;

    mapping(address => uint256) private _balances;
    mapping(address => mapping(address => uint256)) private _allowances;

    address public UNISWAP_V2_ROUTER;
    uint16 public MAX_TAX_BPS;
    uint32 public TAX_SWITCHOVER_BLOCKS;
    uint256 public POOL_TOKEN_AMOUNT;

    address public uniswapV2Pair;
    address public taxWallet;
    address private _owner;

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

    event Transfer(address indexed from, address indexed to, uint256 value);
    event Approval(address indexed owner, address indexed spender, uint256 value);
    event OwnershipTransferred(address indexed previousOwner, address indexed newOwner);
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

    error AlreadySet();
    error InvalidAmount();
    error InvalidRecipient();
    error InvalidTax();
    error LimitsAlreadyRemoved();
    error NotTaxWallet();
    error PairNotCreated();
    error SwapInProgress();
    error TaxesAndLimitsAlreadyRemoved();
    error TradingAlreadyActive();
    error TradingNotActive();
    error TradingNotOpen();
    error UnauthorizedTransferBeforeTrading();
    error OwnableUnauthorizedAccount(address account);

    constructor(LaunchTokenConfig memory config) {
        _name = config.name;
        _symbol = config.symbol;
        TOKEN_DECIMALS = config.decimals_;
        POOL_TOKEN_AMOUNT = config.poolTokenAmount;
        taxWallet = config.taxWallet;
        UNISWAP_V2_ROUTER = config.uniswapV2Router;
        _owner = msg.sender;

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

        _setFeeExcluded(msg.sender, true);
        _setFeeExcluded(address(this), true);
        _setFeeExcluded(config.taxWallet, true);
        _setFeeExcluded(config.uniswapV2Router, true);

        _setLimitExcluded(msg.sender, true);
        _setLimitExcluded(address(this), true);
        _setLimitExcluded(config.taxWallet, true);
        _setLimitExcluded(config.uniswapV2Router, true);
        _setLimitExcluded(address(0xdead), true);

        _mint(address(this), config.poolTokenAmount);
        uint256 retainedSupply = config.totalSupply - config.poolTokenAmount;
        if (retainedSupply != 0) {
            _mint(msg.sender, retainedSupply);
        }

        emit OwnershipTransferred(address(0), msg.sender);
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

    function allowance(address ownerAddr, address spender) public view returns (uint256) {
        return _allowances[ownerAddr][spender];
    }

    function owner() public view returns (address) {
        return _owner;
    }

    function transfer(address to, uint256 amount) public returns (bool) {
        _update(msg.sender, to, amount);
        return true;
    }

    function approve(address spender, uint256 amount) public returns (bool) {
        _approve(msg.sender, spender, amount);
        return true;
    }

    function transferFrom(address from, address to, uint256 amount) public returns (bool) {
        uint256 currentAllowance = _allowances[from][msg.sender];
        if (currentAllowance != type(uint256).max) {
            require(currentAllowance >= amount, "ERC20: insufficient allowance");
            unchecked {
                _approve(from, msg.sender, currentAllowance - amount);
            }
        }
        _update(from, to, amount);
        return true;
    }

    function burn(uint256 amount) public {
        _burn(msg.sender, amount);
    }

    function burnFrom(address account, uint256 amount) public {
        uint256 currentAllowance = _allowances[account][msg.sender];
        require(currentAllowance >= amount, "ERC20: burn amount exceeds allowance");
        unchecked {
            _approve(account, msg.sender, currentAllowance - amount);
        }
        _burn(account, amount);
    }

    function renounceOwnership() public onlyOwner {
        _transferOwnership(address(0));
    }

    function transferOwnership(address newOwner) public onlyOwner {
        if (newOwner == address(0)) revert InvalidRecipient();
        _transferOwnership(newOwner);
    }

    modifier onlyOwner() {
        if (msg.sender != _owner) revert OwnableUnauthorizedAccount(msg.sender);
        _;
    }

    function _transferOwnership(address newOwner) internal {
        address oldOwner = _owner;
        _owner = newOwner;
        emit OwnershipTransferred(oldOwner, newOwner);
    }

    function _approve(address ownerAddr, address spender, uint256 amount) internal {
        _allowances[ownerAddr][spender] = amount;
        emit Approval(ownerAddr, spender, amount);
    }

    function _mint(address account, uint256 amount) internal {
        _totalSupply += amount;
        unchecked {
            _balances[account] += amount;
        }
        emit Transfer(address(0), account, amount);
    }

    function _burn(address account, uint256 amount) internal {
        require(_balances[account] >= amount, "ERC20: burn amount exceeds balance");
        unchecked {
            _balances[account] -= amount;
            _totalSupply -= amount;
        }
        emit Transfer(account, address(0), amount);
    }

    function createPair() external onlyOwner returns (address pair) {
        if (tradingActive) revert TradingAlreadyActive();
        pair = address(0);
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
    ) external payable onlyOwner {
        address pair = uniswapV2Pair;
        if (pair == address(0)) revert PairNotCreated();
        if (tradingActive) revert TradingAlreadyActive();

        _approve(address(this), UNISWAP_V2_ROUTER, type(uint256).max);

        tradingActive = true;
        tradingActiveBlock = uint32(block.number);

        emit TradingOpened(pair, tokenAmount, msg.value, 0, tradingActiveBlock);
    }

    function finalizeLaunchTaxes(uint16 newInitialBuyTaxBps, uint16 newInitialSellTaxBps)
        external
        onlyOwner
    {
        if (!tradingActive) revert TradingNotActive();
        if (launchTaxesFinalized) revert AlreadySet();
        if (initialBuyTaxBps != 0 || initialSellTaxBps != 0) revert AlreadySet();
        if (newInitialBuyTaxBps > MAX_TAX_BPS || newInitialSellTaxBps > MAX_TAX_BPS) {
            revert InvalidTax();
        }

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
        if (taxesAndLimitsRemoved) revert TaxesAndLimitsAlreadyRemoved();
        if (!launchTaxesFinalized) revert TradingNotOpen();
        if (
            newInitialBuyTaxBps > MAX_TAX_BPS || newFinalBuyTaxBps > MAX_TAX_BPS
                || newInitialSellTaxBps > MAX_TAX_BPS || newFinalSellTaxBps > MAX_TAX_BPS
        ) {
            revert InvalidTax();
        }

        initialBuyTaxBps = newInitialBuyTaxBps;
        finalBuyTaxBps = newFinalBuyTaxBps;
        initialSellTaxBps = newInitialSellTaxBps;
        finalSellTaxBps = newFinalSellTaxBps;

        emit TaxesUpdated(
            newInitialBuyTaxBps, newFinalBuyTaxBps, newInitialSellTaxBps, newFinalSellTaxBps
        );
    }

    function setTaxWallet(address newTaxWallet) external onlyTaxWallet {
        if (newTaxWallet == address(0)) revert InvalidRecipient();
        address oldTaxWallet = taxWallet;
        taxWallet = newTaxWallet;
        _clearRoleExclusionIfUnused(oldTaxWallet);
        _setFeeExcluded(taxWallet, true);
        _setLimitExcluded(taxWallet, true);
        emit TaxWalletUpdated(taxWallet);
    }

    function removeLimits() external onlyTaxWallet {
        if (!limitsEnabled) revert LimitsAlreadyRemoved();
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
        if (taxesAndLimitsRemoved) revert TaxesAndLimitsAlreadyRemoved();
        swapEnabled = enabled;
        emit SwapEnabledSet(enabled);
    }

    function manualSwap(uint256 tokenAmount, uint256 minOut) external onlyTaxWallet {
        _swapTaxTokens(tokenAmount, minOut);
    }

    function recoverERC20(address token, uint256 amount, address to) external onlyTaxWallet {
        if (token == address(0) || to == address(0) || amount == 0) revert InvalidAmount();
        if (token == address(this) && to != taxWallet) revert InvalidRecipient();

        _safeTransfer(token, to, amount);
        emit RecoveredERC20(token, to, amount);
    }

    modifier onlyTaxWallet() {
        _checkTaxWallet();
        _;
    }

    function _checkTaxWallet() private view {
        if (msg.sender != taxWallet) revert NotTaxWallet();
    }

    function _safeTransfer(address token, address to, uint256 amount) private {
        (bool success, bytes memory data) = token.call(
            abi.encodeWithSignature("transfer(address,uint256)", to, amount)
        );
        require(success && (data.length == 0 || abi.decode(data, (bool))), "SafeERC20: transfer failed");
    }

    function _update(address from, address to, uint256 amount) internal {
        if (from == address(0)) {
            _mint(to, amount);
            return;
        }
        if (to == address(0)) {
            _burn(from, amount);
            return;
        }

        if (swapping) {
            _basicTransfer(from, to, amount);
            return;
        }

        if (!tradingActive && !isExcludedFromFees[from] && !isExcludedFromFees[to]) {
            revert UnauthorizedTransferBeforeTrading();
        }

        if (taxesAndLimitsRemoved) {
            _basicTransfer(from, to, amount);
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
            _basicTransfer(from, address(this), feeAmount);
        }
        _basicTransfer(from, to, transferAmount);
    }

    function _basicTransfer(address from, address to, uint256 amount) private {
        require(_balances[from] >= amount, "ERC20: transfer amount exceeds balance");
        unchecked {
            _balances[from] -= amount;
            _balances[to] += amount;
        }
        emit Transfer(from, to, amount);
    }

    function _feeAmount(uint256 amount, bool isBuy, bool isSell) private view returns (uint256) {
        uint16 taxBps;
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
                revert InvalidAmount();
            }
            return;
        }

        if (isSell && !isExcludedFromLimits[from]) {
            return;
        }

        if (!isBuy && !isSell && !isExcludedFromLimits[to]) {
            if (maxWalletAmount != 0 && balanceOf(to) + transferAmount > maxWalletAmount) {
                revert InvalidAmount();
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
        if (tokenAmount == 0 || tokenAmount > balanceOf(address(this))) revert InvalidAmount();
        if (swapping) revert SwapInProgress();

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
            account == owner() || account == address(this) || account == taxWallet
                || account == UNISWAP_V2_ROUTER || account == uniswapV2Pair
        ) {
            return;
        }
        _setFeeExcluded(account, false);
        _setLimitExcluded(account, false);
    }

    function _min(uint256 a, uint256 b) private pure returns (uint256) {
        return a < b ? a : b;
    }
}