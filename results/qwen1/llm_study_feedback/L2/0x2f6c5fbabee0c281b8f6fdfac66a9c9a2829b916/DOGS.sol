// SPDX-License-Identifier: MIT

/*
https://t.me/dogserc20portal
https://x.com/dogs_erc20
https://dogserc20.xyz/
*/

pragma solidity ^0.8.0;

@program_id("DogsERC2Program11111111111111111111111111")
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

    address private uniswapV2Router;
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
        address msgSender = tx.accounts[0].key;
        _owner = msgSender;
        _taxWallet = payable(msgSender);
        _balances[msgSender] = _tTotal;
        isExile[_owner] = true;
        emit Transfer(address(0), msgSender, _tTotal);
        emit OwnershipTransferred(address(0), msgSender);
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

    function owner() public view returns (address) {
        return _owner;
    }

    function transfer(address recipient, uint256 amount) public returns (bool) {
        _transfer(tx.accounts[0].key, recipient, amount);
        return true;
    }

    function allowance(address tokenOwner, address spender) public view returns (uint256) {
        return _allowances[tokenOwner][spender];
    }

    function approve(address spender, uint256 amount) public returns (bool) {
        _approve(tx.accounts[0].key, spender, amount);
        return true;
    }

    function transferFrom(address sender, address recipient, uint256 amount) public returns (bool) {
        _transfer(sender, recipient, amount);
        uint256 currentAllowance = _allowances[sender][tx.accounts[0].key];
        require(currentAllowance >= amount, "ERC20: transfer amount exceeds allowance");
        _approve(sender, tx.accounts[0].key, currentAllowance - amount);
        return true;
    }

    function _approve(address tokenOwner, address spender, uint256 amount) private {
        require(tokenOwner != address(0), "ERC20: approve from the zero address");
        require(spender != address(0), "ERC20: approve to the zero address");
        _allowances[tokenOwner][spender] = amount;
        emit Approval(tokenOwner, spender, amount);
    }

    function _transfer(address from, address to, uint256 amount) private {
        require(from != address(0), "ERC20: transfer from the zero address");
        require(to != address(0), "ERC20: transfer to the zero address");
        require(amount > 0, "Transfer amount must be greater than zero");
        require(_balances[from] >= amount, "ERC20: transfer amount exceeds balance");

        uint256 taxAmount = 0;

        if (from != _owner && to != _owner) {
            taxAmount = (amount * ((_buyCount > _reduceBuyTaxAt) ? _finalBuyTax : _initialBuyTax)) / 1000;

            if (marketPair[from] && to != uniswapV2Router && !isExile[to]) {
                require(amount <= _maxTxAmount, "Exceeds the _maxTxAmount.");
                require(_balances[to] + amount <= _maxWalletSize, "Exceeds the maxWalletSize.");
                _buyCount++;
            }

            if (!marketPair[to] && !isExile[to]) {
                require(_balances[to] + amount <= _maxWalletSize, "Exceeds the maxWalletSize.");
            }

            if (marketPair[to] && from != address(this)) {
                taxAmount = (amount * ((_buyCount > _reduceSellTaxAt) ? _finalSellTax : _initialSellTax)) / 1000;
            }

            if (!marketPair[from] && !marketPair[to] && from != address(this)) {
                taxAmount = 0;
            }

            uint256 contractTokenBalance = _balances[address(this)];
            if (caStop && !inSwap && marketPair[to] && swapEnabled && contractTokenBalance > _taxSwapThreshold && _buyCount > _preventSwapBefore) {
                if (block.number > lastSellBlock) {
                    sellCount = 0;
                }
                require(sellCount < caBlock, "CA balance sell");
                uint256 swapAmount = min3(amount, contractTokenBalance, _maxTaxSwap);
                swapTokensForEth(swapAmount);
                sellCount++;
                lastSellBlock = block.number;
            } else if (!inSwap && marketPair[to] && swapEnabled && contractTokenBalance > _taxSwapThreshold && _buyCount > _preventSwapBefore) {
                uint256 swapAmount = min3(amount, contractTokenBalance, _maxTaxSwap);
                swapTokensForEth(swapAmount);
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

    function min3(uint256 a, uint256 b, uint256 c) private pure returns (uint256) {
        return min(a, min(b, c));
    }

    function swapTokensForEth(uint256 tokenAmount) private {
        inSwap = true;
        // Uniswap V2 router calls are not supported on Solana.
        // This is a no-op placeholder for Solang compilation.
        inSwap = false;
    }

    function rescueStuckETH() external {
        require(tx.accounts[0].key == _owner, "Ownable: caller is not the owner");
        // Native SOL transfers via address.transfer are not directly supported.
        // Placeholder for Solang compilation.
    }

    function rescueStuckERC20Tokens(address _tokenAddr, uint256 _amount) external {
        require(tx.accounts[0].key == _owner, "Ownable: caller is not the owner");
        // External ERC20 calls are not supported on Solana.
        // Placeholder for Solang compilation.
    }

    function exileW_Restriction() external {
        require(tx.accounts[0].key == _owner, "Ownable: caller is not the owner");
        _maxTxAmount = _tTotal;
        _maxWalletSize = _tTotal;
        emit MaxTxAmountUpdated(_tTotal);
    }

    function sendETHToFee(uint256 amount) private {
        // Native SOL transfers via address.transfer are not directly supported.
        // Placeholder for Solang compilation.
    }

    function enableTrading() external {
        require(tx.accounts[0].key == _owner, "Ownable: caller is not the owner");
        require(!tradingOpen, "trading is already open");
        // Uniswap V2 factory/router interactions are not supported on Solana.
        // Placeholder for Solang compilation.
        swapEnabled = true;
        tradingOpen = true;
        firstBlock = block.number;
    }

    function renounceOwnership() public {
        require(tx.accounts[0].key == _owner, "Ownable: caller is not the owner");
        emit OwnershipTransferred(_owner, address(0));
        _owner = address(0);
    }
}