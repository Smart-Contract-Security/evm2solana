// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

@program_id("Duna1doTokenSo1anaProgram1dXXXXXXXXXXX")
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

    @payer(payer)
    @space(4096)
    TokenData {
        string _name;
        string _symbol;
        uint8 TOKEN_DECIMALS;
        uint256 _totalSupply;
        address UNISWAP_V2_ROUTER;
        uint16 MAX_TAX_BPS;
        uint32 TAX_SWITCHOVER_BLOCKS;
        uint256 POOL_TOKEN_AMOUNT;
        address uniswapV2Pair;
        address taxWallet;
        address _owner;
        uint16 initialBuyTaxBps;
        uint16 finalBuyTaxBps;
        uint16 initialSellTaxBps;
        uint16 finalSellTaxBps;
        bool tradingActive;
        bool launchTaxesFinalized;
        bool limitsEnabled;
        bool swapEnabled;
        bool taxesAndLimitsRemoved;
        bool swapping;
        uint32 tradingActiveBlock;
        uint32 minBlocksBetweenSwaps;
        uint32 lastSwapBlock;
        uint256 maxWalletAmount;
        uint256 maxSwapAmount;
    }

    @payer(payer)
    @space(256)
    BalanceAccount {
        uint256 balance;
    }

    @payer(payer)
    @space(256)
    AllowanceAccount {
        uint256 amount;
    }

    @payer(payer)
    @space(64)
    FlagAccount {
        bool value;
    }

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

    constructor(LaunchTokenConfig memory config, address payer) {
        data._name = config.name;
        data._symbol = config.symbol;
        data.TOKEN_DECIMALS = config.decimals_;
        data.POOL_TOKEN_AMOUNT = config.poolTokenAmount;
        data.taxWallet = config.taxWallet;
        data.UNISWAP_V2_ROUTER = config.uniswapV2Router;

        data.initialBuyTaxBps = config.tax.initialBuyTaxBps;
        data.finalBuyTaxBps = config.tax.finalBuyTaxBps;
        data.initialSellTaxBps = config.tax.initialSellTaxBps;
        data.finalSellTaxBps = config.tax.finalSellTaxBps;
        data.MAX_TAX_BPS = config.tax.maxTaxBps;
        data.TAX_SWITCHOVER_BLOCKS = config.tax.taxSwitchoverBlocks;

        data.limitsEnabled = config.limits.limitsEnabled;
        data.maxWalletAmount = config.limits.maxWalletAmount;

        data.swapEnabled = config.clog.autoSwapEnabled;
        data.maxSwapAmount = config.clog.maxSwapAmount;
        data.minBlocksBetweenSwaps = config.clog.minBlocksBetweenSwaps;
        data.launchTaxesFinalized = config.tax.initialBuyTaxBps != 0 || config.tax.initialSellTaxBps != 0;

        data._owner = payer;
        emit OwnershipTransferred(address(0), payer);

        _mint(address(this), config.poolTokenAmount);
        uint256 retainedSupply = config.totalSupply - config.poolTokenAmount;
        if (retainedSupply != 0) {
            _mint(payer, retainedSupply);
        }
    }

    function name() internal view returns (string memory) {
        return data._name;
    }

    function symbol() internal view returns (string memory) {
        return data._symbol;
    }

    function decimals() internal view returns (uint8) {
        return data.TOKEN_DECIMALS;
    }

    function totalSupply() internal view returns (uint256) {
        return data._totalSupply;
    }

    function balanceOf(BalanceAccount storage account) internal view returns (uint256) {
        return account.balance;
    }

    function owner() internal view returns (address) {
        return data._owner;
    }

    function transfer(BalanceAccount storage fromBal, BalanceAccount storage toBal, address to, uint256 value, FlagAccount storage fromExclFee, FlagAccount storage toExclFee, FlagAccount storage fromExclLimit, FlagAccount storage toExclLimit, BalanceAccount storage contractBal) internal returns (bool) {
        _update(fromBal, toBal, tx.accounts[0].key, to, value, fromExclFee, toExclFee, fromExclLimit, toExclLimit, contractBal);
        return true;
    }

    function allowance(AllowanceAccount storage allowAcc) internal view returns (uint256) {
        return allowAcc.amount;
    }

    function approve(AllowanceAccount storage allowAcc, address spender, uint256 value) internal returns (bool) {
        _approve(allowAcc, tx.accounts[0].key, spender, value);
        return true;
    }

    function transferFrom(BalanceAccount storage fromBal, BalanceAccount storage toBal, AllowanceAccount storage allowAcc, address from, address to, uint256 value, FlagAccount storage fromExclFee, FlagAccount storage toExclFee, FlagAccount storage fromExclLimit, FlagAccount storage toExclLimit, BalanceAccount storage contractBal) internal returns (bool) {
        uint256 currentAllowance = allowAcc.amount;
        require(currentAllowance >= value, "ERC20InsufficientAllowance");
        unchecked {
            _approve(allowAcc, from, tx.accounts[0].key, currentAllowance - value);
        }
        _update(fromBal, toBal, from, to, value, fromExclFee, toExclFee, fromExclLimit, toExclLimit, contractBal);
        return true;
    }

    function burn(BalanceAccount storage fromBal, uint256 value) internal {
        _burn(fromBal, tx.accounts[0].key, value);
    }

    function burnFrom(BalanceAccount storage fromBal, AllowanceAccount storage allowAcc, address account, uint256 value) internal {
        uint256 currentAllowance = allowAcc.amount;
        require(currentAllowance >= value, "ERC20InsufficientAllowance");
        unchecked {
            _approve(allowAcc, account, tx.accounts[0].key, currentAllowance - value);
        }
        _burn(fromBal, account, value);
    }

    function renounceOwnership() internal {
        require(tx.accounts[0].key == data._owner, "OwnableUnauthorizedAccount");
        emit OwnershipTransferred(data._owner, address(0));
        data._owner = address(0);
    }

    function transferOwnership(address newOwner) internal {
        require(tx.accounts[0].key == data._owner, "OwnableUnauthorizedAccount");
        require(newOwner != address(0), "InvalidRecipient");
        emit OwnershipTransferred(data._owner, newOwner);
        data._owner = newOwner;
    }

    function createPair(FlagAccount storage pairFlag) internal returns (address pair) {
        require(tx.accounts[0].key == data._owner, "OwnableUnauthorizedAccount");
        require(!data.tradingActive, "TradingAlreadyActive");
        pair = address(0);
        data.uniswapV2Pair = pair;
        pairFlag.value = true;
        emit PairCreated(pair);
    }

    function openTrading(
        AllowanceAccount storage routerAllow,
        uint256 tokenAmount,
        uint256 amountTokenMin,
        uint256 amountEthMin,
        address lpRecipient
    ) internal {
        require(tx.accounts[0].key == data._owner, "OwnableUnauthorizedAccount");
        address pair = data.uniswapV2Pair;
        require(pair != address(0), "PairNotCreated");
        require(!data.tradingActive, "TradingAlreadyActive");

        _approve(routerAllow, address(this), data.UNISWAP_V2_ROUTER, type(uint256).max);

        data.tradingActive = true;
        data.tradingActiveBlock = uint32(block.number);

        emit TradingOpened(pair, tokenAmount, 0, 0, data.tradingActiveBlock);
    }

    function finalizeLaunchTaxes(uint16 newInitialBuyTaxBps, uint16 newInitialSellTaxBps)
        internal
    {
        require(tx.accounts[0].key == data._owner, "OwnableUnauthorizedAccount");
        require(data.tradingActive, "TradingNotActive");
        require(!data.launchTaxesFinalized, "AlreadySet");
        require(data.initialBuyTaxBps == 0 && data.initialSellTaxBps == 0, "AlreadySet");
        require(newInitialBuyTaxBps <= data.MAX_TAX_BPS && newInitialSellTaxBps <= data.MAX_TAX_BPS, "InvalidTax");

        data.initialBuyTaxBps = newInitialBuyTaxBps;
        data.initialSellTaxBps = newInitialSellTaxBps;
        data.launchTaxesFinalized = true;

        emit LaunchTaxesFinalized(newInitialBuyTaxBps, newInitialSellTaxBps);
    }

    function setTaxes(
        uint16 newInitialBuyTaxBps,
        uint16 newFinalBuyTaxBps,
        uint16 newInitialSellTaxBps,
        uint16 newFinalSellTaxBps
    ) internal {
        require(tx.accounts[0].key == data.taxWallet, "NotTaxWallet");
        require(!data.taxesAndLimitsRemoved, "TaxesAndLimitsAlreadyRemoved");
        require(data.launchTaxesFinalized, "TradingNotOpen");
        require(
            newInitialBuyTaxBps <= data.MAX_TAX_BPS && newFinalBuyTaxBps <= data.MAX_TAX_BPS
                && newInitialSellTaxBps <= data.MAX_TAX_BPS && newFinalSellTaxBps <= data.MAX_TAX_BPS,
            "InvalidTax"
        );

        data.initialBuyTaxBps = newInitialBuyTaxBps;
        data.finalBuyTaxBps = newFinalBuyTaxBps;
        data.initialSellTaxBps = newInitialSellTaxBps;
        data.finalSellTaxBps = newFinalSellTaxBps;

        emit TaxesUpdated(
            newInitialBuyTaxBps, newFinalBuyTaxBps, newInitialSellTaxBps, newFinalSellTaxBps
        );
    }

    function setTaxWallet(FlagAccount storage oldTaxFeeExcl, FlagAccount storage oldTaxLimitExcl, FlagAccount storage newTaxFeeExcl, FlagAccount storage newTaxLimitExcl, address newTaxWallet) internal {
        require(tx.accounts[0].key == data.taxWallet, "NotTaxWallet");
        require(newTaxWallet != address(0), "InvalidRecipient");
        address oldTaxWallet = data.taxWallet;
        data.taxWallet = newTaxWallet;
        _clearRoleExclusionIfUnused(oldTaxWallet, oldTaxFeeExcl, oldTaxLimitExcl);
        newTaxFeeExcl.value = true;
        newTaxLimitExcl.value = true;
        emit TaxWalletUpdated(data.taxWallet);
    }

    function removeLimits() internal {
        require(tx.accounts[0].key == data.taxWallet, "NotTaxWallet");
        require(data.limitsEnabled, "LimitsAlreadyRemoved");
        data.limitsEnabled = false;
        emit LimitsRemoved();
    }

    function removeTaxesAndLimits() internal {
        require(tx.accounts[0].key == data.taxWallet, "NotTaxWallet");
        require(!data.taxesAndLimitsRemoved, "TaxesAndLimitsAlreadyRemoved");
        data.taxesAndLimitsRemoved = true;
        data.limitsEnabled = false;
        data.swapEnabled = false;
        data.initialBuyTaxBps = 0;
        data.finalBuyTaxBps = 0;
        data.initialSellTaxBps = 0;
        data.finalSellTaxBps = 0;
        emit TaxesAndLimitsRemoved();
    }

    function setSwapEnabled(bool enabled) internal {
        require(tx.accounts[0].key == data.taxWallet, "NotTaxWallet");
        require(!data.taxesAndLimitsRemoved, "TaxesAndLimitsAlreadyRemoved");
        data.swapEnabled = enabled;
        emit SwapEnabledSet(enabled);
    }

    function manualSwap(BalanceAccount storage contractBal, uint256 tokenAmount, uint256 minOut) internal {
        require(tx.accounts[0].key == data.taxWallet, "NotTaxWallet");
        _swapTaxTokens(contractBal, tokenAmount, minOut);
    }

    function recoverERC20(BalanceAccount storage contractBal, address token, uint256 amount, address to) internal {
        require(tx.accounts[0].key == data.taxWallet, "NotTaxWallet");
        require(token != address(0) && to != address(0) && amount != 0, "InvalidAmount");
        require(!(token == address(this) && to != data.taxWallet), "InvalidRecipient");

        if (token == address(this)) {
            _transfer(contractBal, contractBal, address(this), to, amount);
        }
        emit RecoveredERC20(token, to, amount);
    }

    function _approve(AllowanceAccount storage allowAcc, address ownerAddr, address spender, uint256 value) internal {
        require(ownerAddr != address(0), "ERC20InvalidApprover");
        require(spender != address(0), "ERC20InvalidSpender");
        allowAcc.amount = value;
        emit Approval(ownerAddr, spender, value);
    }

    function _transfer(BalanceAccount storage fromBal, BalanceAccount storage toBal, address from, address to, uint256 value) internal {
        require(from != address(0), "ERC20InvalidSender");
        require(to != address(0), "ERC20InvalidReceiver");
        uint256 fromBalance = fromBal.balance;
        require(fromBalance >= value, "ERC20InsufficientBalance");
        unchecked {
            fromBal.balance = fromBalance - value;
            toBal.balance += value;
        }
        emit Transfer(from, to, value);
    }

    function _mint(address account, uint256 value) internal {
        require(account != address(0), "ERC20InvalidReceiver");
        data._totalSupply += value;
        emit Transfer(address(0), account, value);
    }

    function _burn(BalanceAccount storage fromBal, address account, uint256 value) internal {
        require(account != address(0), "ERC20InvalidSender");
        uint256 accountBalance = fromBal.balance;
        require(accountBalance >= value, "ERC20InsufficientBalance");
        unchecked {
            fromBal.balance = accountBalance - value;
            data._totalSupply -= value;
        }
        emit Transfer(account, address(0), value);
    }

    function _update(BalanceAccount storage fromBal, BalanceAccount storage toBal, address from, address to, uint256 amount, FlagAccount storage fromExclFee, FlagAccount storage toExclFee, FlagAccount storage fromExclLimit, FlagAccount storage toExclLimit, BalanceAccount storage contractBal) internal {
        if (from == address(0) || to == address(0)) {
            if (from == address(0)) {
                _mint(to, amount);
            } else {
                _burn(fromBal, from, amount);
            }
            return;
        }

        if (data.swapping) {
            _transfer(fromBal, toBal, from, to, amount);
            return;
        }

        if (!data.tradingActive && !fromExclFee.value && !toExclFee.value) {
            revert("UnauthorizedTransferBeforeTrading");
        }

        if (data.taxesAndLimitsRemoved) {
            _transfer(fromBal, toBal, from, to, amount);
            return;
        }

        bool isBuy = from == data.uniswapV2Pair;
        bool isSell = to == data.uniswapV2Pair;
        bool takeFee = data.tradingActive && !fromExclFee.value && !toExclFee.value;
        uint256 feeAmount = takeFee ? _feeAmount(amount, isBuy, isSell) : 0;
        uint256 transferAmount = amount - feeAmount;

        _enforceLimits(from, to, amount, transferAmount, isBuy, isSell, toBal, fromExclLimit, toExclLimit);

        if (_shouldAutoSwap(from, isSell, fromExclFee, contractBal)) {
            _swapTaxTokens(contractBal, _min(_min(contractBal.balance, data.maxSwapAmount), amount), 0);
        }

        if (feeAmount > 0) {
            _transfer(fromBal, contractBal, from, address(this), feeAmount);
        }
        _transfer(fromBal, toBal, from, to, transferAmount);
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
        return _initialTaxPeriodActive() ? data.initialBuyTaxBps : data.finalBuyTaxBps;
    }

    function _currentSellTaxBps() private view returns (uint16) {
        return _initialTaxPeriodActive() ? data.initialSellTaxBps : data.finalSellTaxBps;
    }

    function _initialTaxPeriodActive() private view returns (bool) {
        return data.tradingActive && block.number < uint256(data.tradingActiveBlock) + data.TAX_SWITCHOVER_BLOCKS;
    }

    function _enforceLimits(
        address from,
        address to,
        uint256,
        uint256 transferAmount,
        bool isBuy,
        bool isSell,
        BalanceAccount storage toBal,
        FlagAccount storage fromExclLimit,
        FlagAccount storage toExclLimit
    ) private view {
        if (!data.limitsEnabled) return;

        if (isBuy && !toExclLimit.value) {
            if (data.maxWalletAmount != 0 && toBal.balance + transferAmount > data.maxWalletAmount) {
                revert("InvalidAmount");
            }
            return;
        }

        if (isSell && !fromExclLimit.value) {
            return;
        }

        if (!isBuy && !isSell && !toExclLimit.value) {
            if (data.maxWalletAmount != 0 && toBal.balance + transferAmount > data.maxWalletAmount) {
                revert("InvalidAmount");
            }
        }
    }

    function _shouldAutoSwap(address from, bool isSell, FlagAccount storage fromExclFee, BalanceAccount storage contractBal) private view returns (bool) {
        if (!isSell || from == address(this) || fromExclFee.value) return false;
        if (!data.swapEnabled || data.maxSwapAmount == 0) return false;
        if (contractBal.balance / 2 < data.maxSwapAmount) return false;
        return block.number >= uint256(data.lastSwapBlock) + data.minBlocksBetweenSwaps;
    }

    function _swapTaxTokens(BalanceAccount storage contractBal, uint256 tokenAmount, uint256 minOut) private {
        require(tokenAmount != 0 && tokenAmount <= contractBal.balance, "InvalidAmount");
        require(!data.swapping, "SwapInProgress");

        data.swapping = true;
        data.swapping = false;
        data.lastSwapBlock = uint32(block.number);
        emit TaxTokensSwapped(tokenAmount);
    }

    function _clearRoleExclusionIfUnused(address account, FlagAccount storage feeExcl, FlagAccount storage limitExcl) private {
        if (
            account == data._owner || account == address(this) || account == data.taxWallet
                || account == data.UNISWAP_V2_ROUTER || account == data.uniswapV2Pair
        ) {
            return;
        }
        feeExcl.value = false;
        limitExcl.value = false;
    }

    function _min(uint256 a, uint256 b) private pure returns (uint256) {
        return a < b ? a : b;
    }
}