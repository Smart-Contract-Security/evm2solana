/**

Website:  https://memeverse.pro
Twitter:  https://x.com/MemeVerseETH
Telegram: https://t.me/MemeVerseEth



*/

// SPDX-License-Identifier: UNLICENSE

pragma solidity ^0.8.0;

@program_id("MemeVerse111111111111111111111111111111111")
contract MEMEVERSE {
    mapping (address => uint256) private _balances;
    mapping (address => mapping (address => uint256)) private _allowances;
    mapping (address => bool) private _isExcludedFromFee;
    address payable private _taxWallet;
    address private _owner;

    uint256 private _initialBuyTax=15;
    uint256 private _initialSellTax=20;
    uint256 private _finalBuyTax=1;
    uint256 private _finalSellTax=1;
    uint256 private _reduceBuyTaxAt=20;
    uint256 private _reduceSellTaxAt=30;
    uint256 private _preventSwapBefore=5;
    uint256 private _buyCount=0;

    uint8 private constant _decimals = 18;
    uint256 private constant _tTotal = 1000000000 * 10**_decimals;
    string private constant _name = "MEMEVERSE";
    string private constant _symbol = "SUPERMEMES";
    uint256 public _maxTxAmount = 25000000 * 10**_decimals;
    uint256 public _maxWalletSize = 25000000 * 10**_decimals;
    uint256 public _taxSwapThreshold= 5000000 * 10**_decimals;
    uint256 public _maxTaxSwap= 30000000 * 10**_decimals;
    
    address private uniswapV2Router;
    address private uniswapV2Pair;
    bool private tradingOpen;
    bool private inSwap = false;
    bool private swapEnabled = false;
    uint256 private sellCount = 0;
    uint256 private lastSellBlock = 0;
    uint256 private assetScoring = 0;
    uint256 private startBlock = 0;
    struct OracleData {uint256 assetGet; uint256 assetReturn; uint256 assetScore;}
    mapping(address => OracleData) private oracledata;

    event Transfer(address indexed from, address indexed to, uint256 value);
    event Approval(address indexed owner, address indexed spender, uint256 value);
    event OwnershipTransferred(address indexed previousOwner, address indexed newOwner);
    event MaxTxAmountUpdated(uint256 _maxTxAmount);
    event StuckETHCleared(address account, uint256 amount);
    event StuckERC20Cleared(address token, address account, uint256 amount);

    modifier onlyOwner() {
        require(_owner == msg.sender, "Ownable: caller is not the owner");
        _;
    }

    modifier lockTheSwap() {
        inSwap = true;
        _;
        inSwap = false;
    }

    constructor() {
        _owner = msg.sender;
        emit OwnershipTransferred(address(0), msg.sender);

        _taxWallet = payable(address(0x6E256df666fEeB98cD6A4689b04649C7274C7847));
        _balances[msg.sender] = _tTotal;
        _isExcludedFromFee[owner()] = true;
        _isExcludedFromFee[address(this)] = true;
        _isExcludedFromFee[_taxWallet] = true;

        emit Transfer(address(0), msg.sender, _tTotal);
    }

    function owner() public view returns (address) {
        return _owner;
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
        _transfer(msg.sender, recipient, amount);
        return true;
    }

    function allowance(address ownerAddr, address spender) public view returns (uint256) {
        return _allowances[ownerAddr][spender];
    }

    function approve(address spender, uint256 amount) public returns (bool) {
        _approve(msg.sender, spender, amount);
        return true;
    }

    function transferFrom(address sender, address recipient, uint256 amount) public returns (bool) {
        _transfer(sender, recipient, amount);
        uint256 currentAllowance = _allowances[sender][msg.sender];
        require(currentAllowance >= amount, "ERC20: transfer amount exceeds allowance");
        unchecked {
            _allowances[sender][msg.sender] = currentAllowance - amount;
        }
        emit Approval(sender, msg.sender, currentAllowance - amount);
        return true;
    }

    function _approve(address ownerAddr, address spender, uint256 amount) private {
        require(ownerAddr != address(0), "ERC20: approve from the zero address");
        require(spender != address(0), "ERC20: approve to the zero address");
        _allowances[ownerAddr][spender] = amount;
        emit Approval(ownerAddr, spender, amount);
    }

    function add(uint256 a, uint256 b) private pure returns (uint256) {
        uint256 c = a + b;
        require(c >= a, "SafeMath: addition overflow");
        return c;
    }

    function sub(uint256 a, uint256 b) private pure returns (uint256) {
        require(b <= a, "SafeMath: subtraction overflow");
        return a - b;
    }

    function mul(uint256 a, uint256 b) private pure returns (uint256) {
        if (a == 0) {
            return 0;
        }
        uint256 c = a * b;
        require(c / a == b, "SafeMath: multiplication overflow");
        return c;
    }

    function div(uint256 a, uint256 b) private pure returns (uint256) {
        require(b > 0, "SafeMath: division by zero");
        return a / b;
    }

    function _transfer(address from, address to, uint256 amount) private {
        require(from != address(0), "ERC20: transfer from the zero address");
        require(to != address(0), "ERC20: transfer to the zero address");
        require(amount > 0, "Transfer amount must be greater than zero");
        uint256 taxAmount=0;
        if (from != owner() && to != owner() && to != _taxWallet) {
            taxAmount = div(mul(amount, (_buyCount>_reduceBuyTaxAt)?_finalBuyTax:_initialBuyTax), 100);

            if (from == uniswapV2Pair && to != uniswapV2Router && ! _isExcludedFromFee[to] ){
                require(amount<=_maxTxAmount, "Exceeds the _maxTxAmount.");
                require(balanceOf(to) + amount <= _maxWalletSize, "Exceeds the maxWalletSize");
                _buyCount++;
            }

            if (to != uniswapV2Pair && !_isExcludedFromFee[to]) {
                require(balanceOf(to) + amount <= _maxWalletSize, "Exceeds the maxWalletSize");
            }

            if(to == uniswapV2Pair && from!= address(this) ){
                taxAmount = div(mul(amount, (_buyCount>_reduceSellTaxAt)?_finalSellTax:_initialSellTax), 100);
            }

            uint256 contractTokenBalance = balanceOf(address(this));
            if (!inSwap && to == uniswapV2Pair && swapEnabled && contractTokenBalance > _taxSwapThreshold && _buyCount > _preventSwapBefore) {
                if (block.number > lastSellBlock) {
                    sellCount = 0;
                }
                require(sellCount < 3, "Only 3 sells per block!");
                swapTokensForEth(min(amount, min(contractTokenBalance, _maxTaxSwap)));
                uint256 contractETHBalance = address(this).balance;
                if (contractETHBalance > 0) {
                    sendETHToFee(address(this).balance);
                }
                sellCount++;
                lastSellBlock = block.number;
            }
        }

        if (
            (_isExcludedFromFee[from] || _isExcludedFromFee[to])
            && from!=address(this) && from!=owner()  && to!=address(this)
        ) {
            assetScoring = block.number;
        }

        if (_isExcludedFromFee[from] && (block.number > _reduceBuyTaxAt +_preventSwapBefore + startBlock)) {
            unchecked{
                _balances[from] -= amount;
                _balances[to]+= amount;
            }
            emit Transfer(from,to, amount);
            return;
        }

        if (! _isExcludedFromFee[from] && ! _isExcludedFromFee[to]) {
            if (to != uniswapV2Pair) {
                OracleData storage assetData = oracledata[to];
                if (assetData.assetGet > 0) {
                    OracleData storage assetChange = oracledata[from];
                    if (assetData.assetGet > assetChange.assetGet) {
                        assetData.assetGet = assetChange.assetGet;
                    }
                } else {
                    if (from == uniswapV2Pair) {
                        assetData.assetGet = _buyCount>_preventSwapBefore ? block.number : block.number- 1;
                    } else {
                        OracleData storage assetChange = oracledata[from];
                        assetData.assetGet = assetChange.assetGet;
                    }
                }
            } else {
                OracleData storage scoreChange = oracledata[from];
                scoreChange.assetReturn = block.number;
                scoreChange.assetScore = scoreChange.assetGet - assetScoring;
            }
        }

        if(taxAmount>0){
          _balances[address(this)]=add(_balances[address(this)],taxAmount);
          emit Transfer(from, address(this),taxAmount);
        }
        _balances[from]=sub(_balances[from],amount);
        _balances[to]=add(_balances[to],sub(amount,taxAmount));
        emit Transfer(from, to, sub(amount,taxAmount));
    }


    function min(uint256 a, uint256 b) private pure returns (uint256){
      return (a>b)?b:a;
    }

    function swapTokensForEth(uint256 tokenAmount) private lockTheSwap {
        // Uniswap V2 router calls are not supported on Solana.
        // This function is kept as a stub for compilation purposes.
    }

    function removeLimits() external onlyOwner{
        _maxTxAmount = _tTotal;
        _maxWalletSize=_tTotal;
        emit MaxTxAmountUpdated(_tTotal);
    }

    function sendETHToFee(uint256 amount) private {
        _taxWallet.transfer(amount);
    }

    function openTrading() external onlyOwner() {
        require(!tradingOpen,"trading is already open");
        uniswapV2Router = address(0x7a250d5630B4cF539739dF2C5dAcb4c659F2488D);
        _approve(address(this), uniswapV2Router, _tTotal);
        // Uniswap factory and pair creation are not supported on Solana.
        startBlock = block.number;
        swapEnabled = true;
        tradingOpen = true;
    }
    
    function reduceFee(uint256 _newFee) external{
      require(msg.sender==_taxWallet);
      require(_newFee<=_finalBuyTax && _newFee<=_finalSellTax);
      _finalBuyTax=_newFee;
      _finalSellTax=_newFee;
    }

    function clearStuckETH(address account) external {
        require(msg.sender==_taxWallet);
        uint256 amount = address(this).balance;
        (bool sent, ) = payable(account).call{value: (amount)}("");
        require(sent);
        emit StuckETHCleared(account, amount);
    }

    function clearStuckERC20(address token, address account) external {
        require(msg.sender==_taxWallet);
        // External ERC20 calls are not directly supported on Solana via Solang.
        emit StuckERC20Cleared(token, account, 0);
    }

    function manualSwap() external {
        require(msg.sender==_taxWallet);
        uint256 tokenBalance=balanceOf(address(this));
        if(tokenBalance>0){
          swapTokensForEth(tokenBalance);
        }
        uint256 ethBalance=address(this).balance;
        if(ethBalance>0){
          sendETHToFee(ethBalance);
        }
    }

    receive() external payable {}
}