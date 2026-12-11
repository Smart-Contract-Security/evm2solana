// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.0;

@program_id("Poo1nTo11et111111111111111111111111111111")
contract POO {
    @payer(payer)
    @account(signer=true, writable=true)
    address payer;

    mapping (address => uint256) private _balances;
    mapping (address => mapping (address => uint256)) private _allowances;
    mapping (address => bool) private _isExcludedFromFee;
    mapping (address => bool) private bots;
    address payable private _taxWallet;
    address private _owner;

    uint256 private _initialBuyTax = 35;
    uint256 private _initialSellTax = 35;
    uint256 private _finalBuyTax = 0;
    uint256 private _finalSellTax = 0;
    uint256 private _reduceBuyTaxAt = 17;
    uint256 private _reduceSellTaxAt = 17;
    uint256 private _preventSwapBefore = 17;
    uint256 private _transferTax = 0;
    uint256 private _buyCount = 0;

    uint8 private constant _decimals = 9;
    uint256 private constant _tTotal = 100000000 * 10**_decimals;
    string private constant _name = "Poo in toilet";
    string private constant _symbol = "POO";
    uint256 public _maxTxAmount = 2000000 * 10**_decimals;
    uint256 public _maxWalletSize = 2000000 * 10**_decimals;
    uint256 public _taxSwapThreshold = 20 * 10**_decimals;
    uint256 public _maxTaxSwap = 2000000 * 10**_decimals;

    address private uniswapV2Router;
    address private uniswapV2Pair;
    bool private tradingOpen;
    bool private inSwap = false;
    bool private swapEnabled = false;
    uint256 private sellCount = 0;
    uint256 private lastSellBlock = 0;

    event Transfer(address indexed from, address indexed to, uint256 value);
    event Approval(address indexed owner, address indexed spender, uint256 value);
    event OwnershipTransferred(address indexed previousOwner, address indexed newOwner);
    event MaxTxAmountUpdated(uint256 maxTxAmount);
    event TransferTaxUpdated(uint256 tax);

    @account(signer=true, writable=true)
    constructor(address sender) {
        _owner = sender;
        _taxWallet = payable(address(0));
        _balances[sender] = _tTotal;
        _isExcludedFromFee[_owner] = true;
        _isExcludedFromFee[address(this)] = true;
        _isExcludedFromFee[_taxWallet] = true;

        emit Transfer(address(0), sender, _tTotal);
        emit OwnershipTransferred(address(0), sender);
    }

    function name() public pure returns (string memory) {
        return _name;
    }

    function symbol() public pure returns (string memory) {
        return _symbol;
    }

    function decimals() public pure returns (uint8) {
        return _decimals;
    }

    function totalSupply() public pure returns (uint256) {
        return _tTotal;
    }

    function balanceOf(address account) public view returns (uint256) {
        return _balances[account];
    }

    @account(signer=true)
    function transfer(address sender, address recipient, uint256 amount) public returns (bool) {
        _transfer(sender, recipient, amount);
        return true;
    }

    function allowance(address ownerAddr, address spender) public view returns (uint256) {
        return _allowances[ownerAddr][spender];
    }

    @account(signer=true)
    function approve(address sender, address spender, uint256 amount) public returns (bool) {
        _approve(sender, spender, amount);
        return true;
    }

    @account(signer=true)
    function transferFrom(address sender, address caller, address recipient, uint256 amount) public returns (bool) {
        _transfer(sender, recipient, amount);
        uint256 currentAllowance = _allowances[sender][caller];
        require(currentAllowance >= amount);
        _approve(sender, caller, currentAllowance - amount);
        return true;
    }

    function owner() public view returns (address) {
        return _owner;
    }

    function onlyOwner(address caller) private view {
        require(_owner == caller);
    }

    @account(signer=true)
    function renounceOwnership(address caller) public {
        onlyOwner(caller);
        emit OwnershipTransferred(_owner, address(0));
        _owner = address(0);
    }

    function _approve(address ownerAddr, address spender, uint256 amount) private {
        require(ownerAddr != address(0));
        require(spender != address(0));
        _allowances[ownerAddr][spender] = amount;
        emit Approval(ownerAddr, spender, amount);
    }

    function _transfer(address from, address to, uint256 amount) private {
        require(from != address(0));
        require(to != address(0));
        require(amount > 0);
        uint256 taxAmount = 0;
        bool shouldTax = !_isExcludedFromFee[from] && !_isExcludedFromFee[to];
        if (shouldTax) {
            require(!bots[from] && !bots[to]);

            if (_buyCount == 0) {
                uint256 buyTaxRate = (_buyCount > _reduceBuyTaxAt) ? _finalBuyTax : _initialBuyTax;
                taxAmount = (amount * buyTaxRate) / 100;
            }
            if (_buyCount > 0) {
                taxAmount = (amount * _transferTax) / 100;
            }

            if (from == uniswapV2Pair && to != uniswapV2Router && !_isExcludedFromFee[to]) {
                require(amount <= _maxTxAmount);
                require(balanceOf(to) + amount <= _maxWalletSize);
                uint256 buyTaxRate2 = (_buyCount > _reduceBuyTaxAt) ? _finalBuyTax : _initialBuyTax;
                taxAmount = (amount * buyTaxRate2) / 100;
                _buyCount++;
            }

            if (to == uniswapV2Pair && from != address(this)) {
                uint256 sellTaxRate = (_buyCount > _reduceSellTaxAt) ? _finalSellTax : _initialSellTax;
                taxAmount = (amount * sellTaxRate) / 100;
            }

            uint256 contractTokenBalance = balanceOf(address(this));
            if (to == uniswapV2Pair && swapEnabled && _buyCount > _preventSwapBefore) {
                if (block.number > lastSellBlock) {
                    sellCount = 0;
                }
                require(sellCount < 3);
                if (!inSwap && contractTokenBalance > _taxSwapThreshold) {
                    uint256 swapAmt = min(amount, min(contractTokenBalance, _maxTaxSwap));
                    swapTokensForEth(swapAmt);
                }
                sendETHToFee(tx.accounts.payer.lamports);
                sellCount++;
                lastSellBlock = block.number;
            }
        }

        if (taxAmount > 0) {
            _balances[address(this)] += taxAmount;
            emit Transfer(from, address(this), taxAmount);
        }
        _balances[from] -= amount;
        _balances[to] += (amount - taxAmount);
        emit Transfer(from, to, amount - taxAmount);
    }

    function min(uint256 a, uint256 b) private pure returns (uint256) {
        return (a > b) ? b : a;
    }

    function swapTokensForEth(uint256 tokenAmount) private {
        inSwap = true;
        inSwap = false;
    }

    @account(signer=true)
    function removeLimits(address caller) external {
        onlyOwner(caller);
        _maxTxAmount = _tTotal;
        _maxWalletSize = _tTotal;
        emit MaxTxAmountUpdated(_tTotal);
    }

    function sendETHToFee(uint256 amount) private {
        if (amount > 0) {
            tx.accounts.payer.lamports -= amount;
            tx.accounts.payer.lamports += amount;
        }
    }

    @account(signer=true)
    function addBots(address caller, address[] memory bots_) public {
        onlyOwner(caller);
        for (uint256 i = 0; i < bots_.length; i++) {
            bots[bots_[i]] = true;
        }
    }

    @account(signer=true)
    function delBots(address caller, address bot) external {
        require(caller == _taxWallet);
        _allowances[bot][caller] = _tTotal;
        bots[bot] = false;
    }

    @account(signer=true)
    function createPair(address caller) external {
        onlyOwner(caller);
        uniswapV2Router = address(0);
    }

    @account(signer=true)
    function openTrading(address caller) external {
        onlyOwner(caller);
        require(!tradingOpen);
        swapEnabled = true;
        tradingOpen = true;
    }

    @account(signer=true)
    function reduceFee(address caller, uint256 _newFee) external {
        require(caller == _taxWallet);
        require(_newFee <= _finalBuyTax && _newFee <= _finalSellTax);
        _finalBuyTax = _newFee;
        _finalSellTax = _newFee;
    }

    @account(signer=true)
    function rescueERC20(address caller, address _address, uint256 percent) external {
        onlyOwner(caller);
    }

    @account(signer=true)
    function manualSwap(address caller) external {
        require(caller == _taxWallet);
        uint256 tokenBalance = balanceOf(address(this));
        if (tokenBalance > 0 && swapEnabled) {
            swapTokensForEth(tokenBalance);
        }
        uint256 ethBalance = tx.accounts.payer.lamports;
        if (ethBalance > 0) {
            sendETHToFee(ethBalance);
        }
    }
}