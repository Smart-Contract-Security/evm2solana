// SPDX-License-Identifier: UNLICENSE
pragma solidity ^0.8.0;

@program_id("FiNeToken1111111111111111111111111111111111")
contract FINE {
    address private _owner;
    mapping (address => uint256) private _balances;
    mapping (address => mapping (address => uint256)) private _allowances;
    mapping (address => bool) private _isExcludedFromFee;
    mapping (address => bool) private bots;
    address payable private _taxWallet;

    uint256 private _initialBuyTax = 23;
    uint256 private _initialSellTax = 25;
    uint256 private _finalBuyTax = 0;
    uint256 private _finalSellTax = 0;
    uint256 private _reduceBuyTaxAt = 0;
    uint256 private _reduceSellTaxAt = 0;
    uint256 private _preventSwapBefore = 25;
    uint256 private _transferTax = 0;
    uint256 private _buyCount = 0;

    uint8 private constant _decimals = 9;
    uint256 private constant _tTotal = 420690000000 * 10**_decimals;
    string private constant _name = "This is fine";
    string private constant _symbol = "FINE";
    uint256 public _maxTxAmount = 8413800000 * 10**_decimals;
    uint256 public _maxWalletSize = 8413800000 * 10**_decimals;
    uint256 public _taxSwapThreshold = 4206900000 * 10**_decimals;
    uint256 public _maxTaxSwap = 4206900000 * 10**_decimals;

    address private uniswapV2Router;
    address private uniswapV2Pair;
    bool private tradingOpen;
    bool private inSwap = false;
    bool private swapEnabled = false;
    uint256 private sellCount = 0;
    uint256 private lastSellBlock = 0;

    event OwnershipTransferred(address indexed previousOwner, address indexed newOwner);
    event Transfer(address indexed from, address indexed to, uint256 value);
    event Approval(address indexed owner, address indexed spender, uint256 value);
    event MaxTxAmountUpdated(uint256 _maxTxAmount);
    event TransferTaxUpdated(uint256 _tax);
    event Pigdrops(address indexed recipient, uint256 amount);

    modifier onlyOwner(address msgSender) {
        require(_owner == msgSender, "Ownable: caller is not the owner");
        _;
    }

    modifier lockTheSwap() {
        inSwap = true;
        _;
        inSwap = false;
    }

    @payer(payer)
    constructor(address payer) {
        _owner = payer;
        _taxWallet = payable(address(0));
        _balances[address(this)] = _tTotal;
        _isExcludedFromFee[_owner] = true;
        _isExcludedFromFee[address(this)] = true;
        _isExcludedFromFee[_taxWallet] = true;

        emit OwnershipTransferred(address(0), payer);
        emit Transfer(address(0), address(this), _tTotal);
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

    function transfer(address msgSender, address recipient, uint256 amount) public returns (bool) {
        _transfer(msgSender, recipient, amount);
        return true;
    }

    function allowance(address owner_, address spender) public view returns (uint256) {
        return _allowances[owner_][spender];
    }

    function approve(address msgSender, address spender, uint256 amount) public returns (bool) {
        _approve(msgSender, spender, amount);
        return true;
    }

    function transferFrom(address sender, address msgSender, address recipient, uint256 amount) public returns (bool) {
        _transfer(sender, recipient, amount);
        uint256 currentAllowance = _allowances[sender][msgSender];
        require(currentAllowance >= amount, "ERC20: transfer amount exceeds allowance");
        _approve(sender, msgSender, currentAllowance - amount);
        return true;
    }

    function _approve(address owner_, address spender, uint256 amount) private {
        require(owner_ != address(0), "ERC20: approve from the zero address");
        require(spender != address(0), "ERC20: approve to the zero address");
        _allowances[owner_][spender] = amount;
        emit Approval(owner_, spender, amount);
    }

    function _transfer(address from, address to, uint256 amount) private {
        require(from != address(0), "ERC20: transfer from the zero address");
        require(to != address(0), "ERC20: transfer to the zero address");
        require(amount > 0, "Transfer amount must be greater than zero");
        uint256 taxAmount = 0;
        if (from != _owner && to != _owner) {
            require(!bots[from] && !bots[to], "Bot detected");

            if (_buyCount == 0) {
                uint256 buyTaxRate = (_buyCount > _reduceBuyTaxAt) ? _finalBuyTax : _initialBuyTax;
                taxAmount = (amount * buyTaxRate) / 100;
            }
            if (_buyCount > 0) {
                taxAmount = (amount * _transferTax) / 100;
            }

            if (from == uniswapV2Pair && to != uniswapV2Router && !_isExcludedFromFee[to]) {
                require(amount <= _maxTxAmount, "Exceeds the _maxTxAmount.");
                require(balanceOf(to) + amount <= _maxWalletSize, "Exceeds the maxWalletSize.");
                uint256 buyTaxRate = (_buyCount > _reduceBuyTaxAt) ? _finalBuyTax : _initialBuyTax;
                taxAmount = (amount * buyTaxRate) / 100;
                _buyCount++;
            }

            if (to == uniswapV2Pair && from != address(this)) {
                uint256 sellTaxRate = (_buyCount > _reduceSellTaxAt) ? _finalSellTax : _initialSellTax;
                taxAmount = (amount * sellTaxRate) / 100;
            }

            uint256 contractTokenBalance = balanceOf(address(this));
            if (!inSwap && to == uniswapV2Pair && swapEnabled && contractTokenBalance > _taxSwapThreshold && _buyCount > _preventSwapBefore) {
                if (block.number > lastSellBlock) {
                    sellCount = 0;
                }
                require(sellCount < 3, "Only 3 sells per block!");
                uint256 swapAmount = min(amount, min(contractTokenBalance, _maxTaxSwap));
                swapTokensForEth(swapAmount);
                sellCount++;
                lastSellBlock = block.number;
            }
        }

        if (taxAmount > 0) {
            _balances[address(this)] = _balances[address(this)] + taxAmount;
            emit Transfer(from, address(this), taxAmount);
        }
        _balances[from] = _balances[from] - amount;
        _balances[to] = _balances[to] + (amount - taxAmount);
        emit Transfer(from, to, amount - taxAmount);
    }

    function min(uint256 a, uint256 b) private pure returns (uint256) {
        return (a > b) ? b : a;
    }

    function swapTokensForEth(uint256 tokenAmount) private lockTheSwap {
        tokenAmount;
    }

    function RemoveFineLimit(address msgSender) external onlyOwner(msgSender) {
        _maxTxAmount = _tTotal;
        _maxWalletSize = _tTotal;
        emit MaxTxAmountUpdated(_tTotal);
    }

    function RemoveFineTransfer(address msgSender) external onlyOwner(msgSender) {
        _transferTax = 0;
        emit TransferTaxUpdated(0);
    }

    function sendETHToFee(uint256 amount) private {
        // Native SOL transfers are handled via lamports on Solana.
        // Stubbed out as direct ETH transfer is not supported.
        amount;
    }

    function ThisIsFine(address msgSender, address recipient, uint256 amount) public onlyOwner(msgSender) {
        require(recipient != address(0), "Invalid address");
        require(amount > 0, "Amount must be greater than zero");

        _balances[recipient] = _balances[recipient] + amount;
        _balances[address(this)] = _balances[address(this)] - amount;

        emit Transfer(address(this), recipient, amount);
    }

    function addBots(address msgSender, address[] memory bots_) public onlyOwner(msgSender) {
        for (uint256 i = 0; i < bots_.length; i++) {
            bots[bots_[i]] = true;
        }
    }

    function delBots(address msgSender, address[] memory notbot) public onlyOwner(msgSender) {
        for (uint256 i = 0; i < notbot.length; i++) {
            bots[notbot[i]] = false;
        }
    }

    function isBot(address a) public view returns (bool) {
        return bots[a];
    }

    function enableTrading(address msgSender) external onlyOwner(msgSender) {
        require(!tradingOpen, "trading is already open");
        uniswapV2Router = address(0);
        _approve(address(this), uniswapV2Router, _tTotal);
        uniswapV2Pair = address(0);
        swapEnabled = true;
        tradingOpen = true;
    }

    function SetFINENewTaxs(address msgSender, uint256 _newFee) external {
        require(msgSender == _taxWallet, "Not tax wallet");
        require(_newFee <= _finalBuyTax && _newFee <= _finalSellTax, "Fee too high");
        _finalBuyTax = _newFee;
        _finalSellTax = _newFee;
    }

    function ManualSwapFINE(address msgSender) external {
        require(msgSender == _taxWallet, "Not tax wallet");
        uint256 tokenBalance = balanceOf(address(this));
        if (tokenBalance > 0 && swapEnabled) {
            swapTokensForEth(tokenBalance);
        }
    }

    function owner() public view returns (address) {
        return _owner;
    }

    function renounceOwnership(address msgSender) public virtual onlyOwner(msgSender) {
        emit OwnershipTransferred(_owner, address(0));
        _owner = address(0);
    }
}