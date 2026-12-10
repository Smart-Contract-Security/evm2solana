// SPDX-License-Identifier: MIT

/*
https://t.me/dogserc20portal
https://x.com/dogs_erc20
https://dogserc20.xyz/
*/

pragma solidity ^0.8.0;

@program_id("DogsERC20Program111111111111111111111111111")
contract DOGS {
    mapping (address => uint256) private _balances;
    mapping (address => mapping (address => uint256)) private _allowances;
    mapping (address => bool) private isExile;
    mapping (address => bool) public marketPair;
    address payable private _taxWallet;
    address private _owner;
    uint256 firstBlock;

    uint256 private _initialBuyTax = 250;
    uint256 private _initialSellTax = 250;
    uint256 private _finalBuyTax = 0;
    uint256 private _finalSellTax = 0;

    uint256 private _reduceBuyTaxAt = 10;
    uint256 private _reduceSellTaxAt = 10;
    uint256 private _preventSwapBefore = 50;
    uint256 private _buyCount = 0;
    uint256 private sellCount = 0;
    uint256 private lastSellBlock = 0;

    uint8 private constant _decimals = 9;
    uint256 private constant _tTotal = 420690000000 * 10**uint256(_decimals);
    string private constant _name = "Dogs in the Ethereum World";
    string private constant _symbol = "DOGS";
    uint256 public _maxTxAmount = 4206900000 * 10**uint256(_decimals);
    uint256 public _maxWalletSize = 4206900000 * 10**uint256(_decimals);
    uint256 public _taxSwapThreshold = 42069000 * 10**uint256(_decimals);
    uint256 public _maxTaxSwap = 4206900000 * 10**uint256(_decimals);

    address public uniswapV2Pair;
    bool private tradingOpen;
    uint256 public caBlock = 5;
    bool private inSwap = false;
    bool private swapEnabled = false;
    bool public caStop = true;

    event Transfer(address indexed from, address indexed to, uint256 value);
    event Approval(address indexed owner, address indexed spender, uint256 value);
    event OwnershipTransferred(address indexed previousOwner, address indexed newOwner);
    event MaxTxAmountUpdated(uint256 _maxTxAmount);

    constructor() {
        _owner = msg.sender;
        _taxWallet = payable(msg.sender);
        _balances[msg.sender] = _tTotal;
        isExile[owner()] = true;
        isExile[address(this)] = true;
        emit Transfer(address(0), msg.sender, _tTotal);
        emit OwnershipTransferred(address(0), msg.sender);
    }

    function _msgSender() internal view returns (address) {
        return msg.sender;
    }

    function owner() public view returns (address) {
        return _owner;
    }

    modifier onlyOwner() {
        require(_owner == _msgSender(), "Ownable: caller is not the owner");
        _;
    }

    modifier lockTheSwap() {
        inSwap = true;
        _;
        inSwap = false;
    }

    function renounceOwnership() public virtual onlyOwner {
        emit OwnershipTransferred(_owner, address(0));
        _owner = address(0);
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

    function transfer(address recipient, uint256 amount) public returns (bool) {
        _transfer(_msgSender(), recipient, amount);
        return true;
    }

    function allowance(address tokenOwner, address spender) public view returns (uint256) {
        return _allowances[tokenOwner][spender];
    }

    function approve(address spender, uint256 amount) public returns (bool) {
        _approve(_msgSender(), spender, amount);
        return true;
    }

    function transferFrom(address sender, address recipient, uint256 amount) public returns (bool) {
        _transfer(sender, recipient, amount);
        uint256 currentAllowance = _allowances[sender][_msgSender()];
        require(currentAllowance >= amount, "ERC20: transfer amount exceeds allowance");
        _approve(sender, _msgSender(), currentAllowance - amount);
        return true;
    }

    function _approve(address tokenOwner, address spender, uint256 amount) private {
        require(tokenOwner != address(0), "ERC20: approve from the zero address");
        require(spender != address(0), "ERC20: approve to the zero address");
        _allowances[tokenOwner][spender] = amount;
        emit Approval(tokenOwner, spender, amount);
    }

    function _add(uint256 a, uint256 b) private pure returns (uint256) {
        uint256 c = a + b;
        require(c >= a, "SafeMath: addition overflow");
        return c;
    }

    function _sub(uint256 a, uint256 b) private pure returns (uint256) {
        require(b <= a, "SafeMath: subtraction overflow");
        return a - b;
    }

    function _mul(uint256 a, uint256 b) private pure returns (uint256) {
        if (a == 0) {
            return 0;
        }
        uint256 c = a * b;
        require(c / a == b, "SafeMath: multiplication overflow");
        return c;
    }

    function _div(uint256 a, uint256 b) private pure returns (uint256) {
        require(b > 0, "SafeMath: division by zero");
        return a / b;
    }

    function _transfer(address from, address to, uint256 amount) private {
        require(from != address(0), "ERC20: transfer from the zero address");
        require(to != address(0), "ERC20: transfer to the zero address");
        require(amount > 0, "Transfer amount must be greater than zero");
        uint256 taxAmount = 0;

        if (from != owner() && to != owner()) {
            uint256 buyTaxRate = (_buyCount > _reduceBuyTaxAt) ? _finalBuyTax : _initialBuyTax;
            taxAmount = _div(_mul(amount, buyTaxRate), 1000);

            if (marketPair[from] && !isExile[to]) {
                require(amount <= _maxTxAmount, "Exceeds the _maxTxAmount.");
                require(_add(balanceOf(to), amount) <= _maxWalletSize, "Exceeds the maxWalletSize.");
                _buyCount++;
            }

            if (!marketPair[to] && !isExile[to]) {
                require(_add(balanceOf(to), amount) <= _maxWalletSize, "Exceeds the maxWalletSize.");
            }

            if (marketPair[to] && from != address(this)) {
                uint256 sellTaxRate = (_buyCount > _reduceSellTaxAt) ? _finalSellTax : _initialSellTax;
                taxAmount = _div(_mul(amount, sellTaxRate), 1000);
            }

            if (!marketPair[from] && !marketPair[to] && from != address(this)) {
                taxAmount = 0;
            }

            uint256 contractTokenBalance = balanceOf(address(this));
            if (caStop && !inSwap && marketPair[to] && swapEnabled && contractTokenBalance > _taxSwapThreshold && _buyCount > _preventSwapBefore) {
                if (block.number > lastSellBlock) {
                    sellCount = 0;
                }
                require(sellCount < caBlock, "CA balance sell");
                sellCount++;
                lastSellBlock = block.number;
            }
        }

        if (taxAmount > 0) {
            _balances[address(this)] = _add(_balances[address(this)], taxAmount);
            emit Transfer(from, address(this), taxAmount);
        }
        _balances[from] = _sub(_balances[from], amount);
        uint256 transferAmount = _sub(amount, taxAmount);
        _balances[to] = _add(_balances[to], transferAmount);
        emit Transfer(from, to, transferAmount);
    }

    function min(uint256 a, uint256 b) private pure returns (uint256) {
        return (a > b) ? b : a;
    }

    function rescueStuckETH() external onlyOwner {
        _taxWallet.transfer(address(this).balance);
    }

    function exileW_Restriction() external onlyOwner {
        _maxTxAmount = _tTotal;
        _maxWalletSize = _tTotal;
        emit MaxTxAmountUpdated(_tTotal);
    }

    function enableTrading() external onlyOwner {
        require(!tradingOpen, "trading is already open");
        swapEnabled = true;
        tradingOpen = true;
        firstBlock = block.number;
    }

    receive() external payable {}
}