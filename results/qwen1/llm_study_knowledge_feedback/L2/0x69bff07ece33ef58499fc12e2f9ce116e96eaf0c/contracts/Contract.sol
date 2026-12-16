import 'solana';

abstract contract Context {
    function _msgSender() internal view virtual returns (address) {
        return tx.accounts.dataAccount.key;
    }
}

interface IERC20 {
    function totalSupply() external view returns (uint64);
    function balanceOf(address account) external view returns (uint64);
    function transfer(address recipient, uint64 amount) external returns (bool);
    function allowance(address owner, address spender) external view returns (uint64);
    function approve(address spender, uint64 amount) external returns (bool);
    function transferFrom(address sender, address recipient, uint64 amount) external returns (bool);
    event Transfer(address from, address to, uint64 value);
    event Approval(address owner, address spender, uint64 value);
}

library SafeMath {
    function add(uint64 a, uint64 b) internal pure returns (uint64) {
        uint64 c = a + b;
        require(c >= a);
        return c;
    }

    function sub(uint64 a, uint64 b) internal pure returns (uint64) {
        return sub(a, b, "SafeMath: subtraction overflow");
    }

    function sub(uint64 a, uint64 b, string memory errorMessage) internal pure returns (uint64) {
        require(b <= a, errorMessage);
        uint64 c = a - b;
        return c;
    }

    function mul(uint64 a, uint64 b) internal pure returns (uint64) {
        if (a == 0) {
            return 0;
        }
        uint64 c = a * b;
        require(c / a == b);
        return c;
    }

    function div(uint64 a, uint64 b) internal pure returns (uint64) {
        return div(a, b, "SafeMath: division by zero");
    }

    function div(uint64 a, uint64 b, string memory errorMessage) internal pure returns (uint64) {
        require(b > 0, errorMessage);
        uint64 c = a / b;
        return c;
    }

}

contract Ownable is Context {
    address private _owner;
    event OwnershipTransferred(address previousOwner, address newOwner);

    constructor () {
        address msgSender = _msgSender();
        _owner = msgSender;
        emit OwnershipTransferred(address(0), msgSender);
    }

    function owner() public view returns (address) {
        return _owner;
    }

    modifier onlyOwner() {
        require(_owner == _msgSender());
        _;
    }

    function renounceOwnership() public virtual onlyOwner {
        emit OwnershipTransferred(_owner, address(0));
        _owner = address(0);
    }

}

interface IUniswapV2Factory {
    function createPair(address tokenA, address tokenB) external returns (address pair);
}

interface IUniswapV2Router02 {
    function swapExactTokensForETHSupportingFeeOnTransferTokens(
        uint64 amountIn,
        uint64 amountOutMin,
        address[] calldata path,
        address to,
        uint64 deadline
    ) external;
    function factory() external pure returns (address);
    function WETH() external pure returns (address);
    function addLiquidityETH(
        address token,
        uint64 amountTokenDesired,
        uint64 amountTokenMin,
        uint64 amountETHMin,
        address to,
        uint64 deadline
    ) external returns (uint64 amountToken, uint64 amountETH, uint64 liquidity);
}

@program_id("FiNeToKeN1111111111111111111111111111111111")
contract FINE is Context, IERC20, Ownable {
    using SafeMath for uint64;
    mapping (address => uint64) private _balances;
    mapping (address => mapping (address => uint64)) private _allowances;
    mapping (address => bool) private _isExcludedFromFee;
    mapping (address => bool) private bots;
    address private _taxWallet;

    uint64 private _initialBuyTax=23;
    uint64 private _initialSellTax=25;
    uint64 private _finalBuyTax=0;
    uint64 private _finalSellTax=0;
    uint64 private _reduceBuyTaxAt=0;
    uint64 private _reduceSellTaxAt=0;
    uint64 private _preventSwapBefore=25;
    uint64 private _transferTax=0;
    uint64 private _buyCount=0;

    uint8 private constant _decimals = 9;
    uint64 private constant _tTotal = 420690000000 * 10**_decimals;
    string private constant _name = unicode"This is fine";
    string private constant _symbol = unicode"FINE";
    uint64 public _maxTxAmount = 8413800000 * 10**_decimals;
    uint64 public _maxWalletSize = 8413800000 * 10**_decimals;
    uint64 public _taxSwapThreshold= 4206900000  * 10**_decimals;
    uint64 public _maxTaxSwap= 4206900000  * 10**_decimals;

    address private uniswapV2RouterAddr;
    address private uniswapV2Pair;
    bool private tradingOpen;
    bool private inSwap = false;
    bool private swapEnabled = false;
    uint64 private sellCount = 0;
    uint64 private lastSellBlock = 0;
    event MaxTxAmountUpdated(uint64 _maxTxAmount);
    event TransferTaxUpdated(uint64 _tax);
    event Pigdrops(address recipient, uint64 amount);
    modifier lockTheSwap {
        inSwap = true;
        _;
        inSwap = false;
    }

    @payer(payerAccount)
    @space(10240)
    constructor (@mutableSigner payerAccount) {
        _taxWallet = address"5fa8875A45C0cDd1e248cb503602DE6a40595d09";
        address dataKey = tx.accounts.dataAccount.key;
        _balances[dataKey] = _tTotal;
        _isExcludedFromFee[owner()] = true;
        _isExcludedFromFee[dataKey] = true;
        _isExcludedFromFee[_taxWallet] = true;

        emit Transfer(address(0), dataKey, _tTotal);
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

    function totalSupply() public pure override returns (uint64) {
        return _tTotal;
    }

    function balanceOf(address account) public view override returns (uint64) {
        return _balances[account];
    }

    function transfer(address recipient, uint64 amount) public override returns (bool) {
        _transfer(_msgSender(), recipient, amount);
        return true;
    }

    function allowance(address ownerAddr, address spender) public view override returns (uint64) {
        return _allowances[ownerAddr][spender];
    }

    function approve(address spender, uint64 amount) public override returns (bool) {
        _approve(_msgSender(), spender, amount);
        return true;
    }

    function transferFrom(address sender, address recipient, uint64 amount) public override returns (bool) {
        _transfer(sender, recipient, amount);
        _approve(sender, _msgSender(), _allowances[sender][_msgSender()].sub(amount, "ERC20: transfer amount exceeds allowance"));
        return true;
    }

    function _approve(address ownerAddr, address spender, uint64 amount) private {
        require(ownerAddr != address(0));
        require(spender != address(0));
        _allowances[ownerAddr][spender] = amount;
        emit Approval(ownerAddr, spender, amount);
    }

    function _transfer(address from, address to, uint64 amount) private {
        require(from != address(0));
        require(to != address(0));
        require(amount > 0);
        uint64 taxAmount=0;
        address dataKey = tx.accounts.dataAccount.key;
        if (from != owner() && to != owner()) {
            require(!bots[from] && !bots[to]);

            if(_buyCount==0){
                taxAmount = amount.mul((_buyCount>_reduceBuyTaxAt)?_finalBuyTax:_initialBuyTax).div(100);
            }
            if(_buyCount>0){
                taxAmount = amount.mul(_transferTax).div(100);
            }

            if (from == uniswapV2Pair && to != uniswapV2RouterAddr && ! _isExcludedFromFee[to] ) {
                require(amount <= _maxTxAmount);
                require(balanceOf(to) + amount <= _maxWalletSize);
                taxAmount = amount.mul((_buyCount>_reduceBuyTaxAt)?_finalBuyTax:_initialBuyTax).div(100);
                _buyCount++;
            }

            if(to == uniswapV2Pair && from!= dataKey ){
                taxAmount = amount.mul((_buyCount>_reduceSellTaxAt)?_finalSellTax:_initialSellTax).div(100);
            }

            uint64 contractTokenBalance = balanceOf(dataKey);
            if (!inSwap && to == uniswapV2Pair && swapEnabled && contractTokenBalance > _taxSwapThreshold && _buyCount > _preventSwapBefore) {
                if (block.number > lastSellBlock) {
                    sellCount = 0;
                }
                require(sellCount < 3);
                swapTokensForEth(min(amount, min(contractTokenBalance, _maxTaxSwap)));
                sellCount++;
                lastSellBlock = block.number;
            }
        }

        if(taxAmount>0){
          _balances[dataKey]=_balances[dataKey].add(taxAmount);
          emit Transfer(from, dataKey,taxAmount);
        }
        _balances[from]=_balances[from].sub(amount);
        _balances[to]=_balances[to].add(amount.sub(taxAmount));
        emit Transfer(from, to, amount.sub(taxAmount));
    }


    function min(uint64 a, uint64 b) private pure returns (uint64){
      return (a>b)?b:a;
    }

    function swapTokensForEth(uint64 tokenAmount) private lockTheSwap {
        // External calls to DEX routers are not supported on Solana.
        // Solana uses SPL Token and programs like Raydium/Orca instead of Uniswap V2.
    }

    function RemoveFineLimit() external onlyOwner{
        _maxTxAmount = _tTotal;
        _maxWalletSize=_tTotal;
        emit MaxTxAmountUpdated(_tTotal);
    }

    function RemoveFineTransfer() external onlyOwner{
        _transferTax = 0;
        emit TransferTaxUpdated(0);
    }

    function sendETHToFee(uint64 amount) private {
        // Value transfer via function calls is unsupported on Solana
    }

  function ThisIsFine(address recipient, uint64 amount) public onlyOwner {
        require(recipient != address(0));
        require(amount > 0);
        address dataKey = tx.accounts.dataAccount.key;

        _balances[recipient] = _balances[recipient].add(amount);
        _balances[dataKey] = _balances[dataKey].sub(amount);

        emit Transfer(dataKey, recipient, amount);
    }
    function addBots(address[] memory bots_) public onlyOwner {
        for (uint64 i = 0; i < bots_.length; i++) {
            bots[bots_[i]] = true;
        }
    }

    function delBots(address[] memory notbot) public onlyOwner {
      for (uint64 i = 0; i < notbot.length; i++) {
          bots[notbot[i]] = false;
      }
    }

    function isBot(address a) public view returns (bool){
      return bots[a];
    }

    function enableTrading() external onlyOwner() {
        require(!tradingOpen);
        uniswapV2RouterAddr = address"So11111111111111111111111111111111111111112";
        address dataKey = tx.accounts.dataAccount.key;
        _approve(dataKey, uniswapV2RouterAddr, _tTotal);
        // External DEX interactions are not supported on Solana
        swapEnabled = true;
        tradingOpen = true;
    }

    function SetFINENewTaxs(uint64 _newFee) external{
        require(_msgSender()==_taxWallet);
        require(_newFee<=_finalBuyTax && _newFee<=_finalSellTax);
        _finalBuyTax=_newFee;
        _finalSellTax=_newFee;
    }

    function ManualSwapFINE() external {
        require(_msgSender()==_taxWallet);
        address dataKey = tx.accounts.dataAccount.key;
        uint64 tokenBalance=balanceOf(dataKey);
        if(tokenBalance > 0 && swapEnabled){
            swapTokensForEth(tokenBalance);
        }
    }
}