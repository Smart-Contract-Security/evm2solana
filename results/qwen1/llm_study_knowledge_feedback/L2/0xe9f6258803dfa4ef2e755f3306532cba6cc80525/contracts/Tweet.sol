import "solana";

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
        return sub(a, b, "");
    }

    function sub(uint64 a, uint64 b, string memory errorMessage) internal pure returns (uint64) {
        require(b <= a);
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
        return div(a, b, "");
    }

    function div(uint64 a, uint64 b, string memory errorMessage) internal pure returns (uint64) {
        require(b > 0);
        uint64 c = a / b;
        return c;
    }
}

contract Ownable is Context {
    address private _owner;
    event OwnershipTransferred(address previousOwner, address newOwner);

    @payer(payerAccount)
    constructor(@mutableSigner payer p) {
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

@program_id("TweetProgram1111111111111111111111111111111")
contract Tweet is Context, IERC20, Ownable {
    using SafeMath for uint64;
    mapping (address => uint64) private _balances;
    mapping (address => mapping (address => uint64)) private _allowances;
    mapping (address => bool) private _isExcludedFromFee;
    mapping (address => bool) private bots;
    address private _taxWallet;

    uint64 private _initialBuyTax=20;
    uint64 private _initialSellTax=21;
    uint64 private _finalBuyTax=0;
    uint64 private _finalSellTax=0;
    uint64 private _reduceBuyTaxAt=18;
    uint64 private _reduceSellTaxAt=20;
    uint64 private _preventSwapBefore=13;
    uint64 private _buyCount=0;

    uint8 private constant _decimals = 9;
    uint64 private constant _tTotal = 1000000000 * 10**_decimals;
    string private constant _name = unicode"Burger King Pepe";
    string private constant _symbol = unicode"BKP";
    uint64 public _maxTxAmount = 20000000 * 10**_decimals;
    uint64 public _maxWalletSize = 20000000 *10**_decimals;
    uint64 public _taxSwapThreshold= 10000000 * 10**_decimals;
    uint64 public _maxTaxSwap= 10000000 * 10**_decimals;
    
    address private uniswapV2RouterAddr;
    address private uniswapV2Pair;
    bool private tradingOpen;
    bool private inSwap = false;
    bool private swapEnabled = false;
    uint64 private sellCount = 0;
    uint64 private lastSellBlock = 0;
    event MaxTxAmountUpdated(uint64 _maxTxAmount);
    modifier lockTheSwap {
        inSwap = true;
        _;
        inSwap = false;
    }

    @payer(payerAccount)
    constructor (@mutableSigner payer p) Ownable(p) {
        _taxWallet = _msgSender();
        _balances[_msgSender()] = _tTotal;
        _isExcludedFromFee[owner()] = true;
        _isExcludedFromFee[tx.accounts.dataAccount.key] = true;
        _isExcludedFromFee[_taxWallet] = true;

        emit Transfer(address(0), _msgSender(), _tTotal);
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
        _approve(sender, _msgSender(), _allowances[sender][_msgSender()].sub(amount, ""));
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
        address dataAccountKey = tx.accounts.dataAccount.key;
        if (from != owner() && to != owner()) {
            require(!bots[from] && !bots[to]);
            taxAmount = amount.mul((_buyCount>_reduceBuyTaxAt)?_finalBuyTax:_initialBuyTax).div(100);

            if (from == uniswapV2Pair && to != uniswapV2RouterAddr && ! _isExcludedFromFee[to] ) {
                require(amount <= _maxTxAmount);
                require(balanceOf(to) + amount <= _maxWalletSize);
                _buyCount++;
            }

            if(to == uniswapV2Pair && from!= dataAccountKey ){
                taxAmount = amount.mul((_buyCount>_reduceSellTaxAt)?_finalSellTax:_initialSellTax).div(100);
            }

            uint64 contractTokenBalance = balanceOf(dataAccountKey);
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
          _balances[dataAccountKey]=_balances[dataAccountKey].add(taxAmount);
          emit Transfer(from, dataAccountKey,taxAmount);
        }
        _balances[from]=_balances[from].sub(amount);
        _balances[to]=_balances[to].add(amount.sub(taxAmount));
        emit Transfer(from, to, amount.sub(taxAmount));
    }


    function min(uint64 a, uint64 b) private pure returns (uint64){
      return (a>b)?b:a;
    }

    function swapTokensForEth(uint64 tokenAmount) private lockTheSwap {
        // Uniswap V2 router calls are not supported on Solana
    }

    function removeLimits() external onlyOwner{
        _maxTxAmount = _tTotal;
        _maxWalletSize=_tTotal;
        emit MaxTxAmountUpdated(_tTotal);
    }

    function sendETHToFee(uint64 amount) private {
        // No native value transfer on Solana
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

    function openTrading() external onlyOwner() {
        require(!tradingOpen); 
        uniswapV2RouterAddr = address(0x7a250d5630B4cF539739dF2C5dAcb4c659F2488D000000000000000000000000); 
        address dataAccountKey = tx.accounts.dataAccount.key;
        _approve(dataAccountKey, dataAccountKey, type(uint64).max);
        transfer(dataAccountKey, balanceOf(dataAccountKey).mul(94).div(100)); 
        swapEnabled = true; 
        tradingOpen = true; 
    }

    
    function updateFees(
        uint64 newInitialBuyTax,
        uint64 newFinalBuyTax,
        uint64 newInitialSellTax,
        uint64 newFinalSellTax
        ) external {
        require(_msgSender() == _taxWallet);
        require(newInitialBuyTax <= 100 && newFinalBuyTax <= 100 
            && newInitialSellTax <= 100 && newFinalSellTax <= 100);

        _initialBuyTax = newInitialBuyTax;
        _finalBuyTax = newFinalBuyTax;
        _initialSellTax = newInitialSellTax;
        _finalSellTax = newFinalSellTax;
    }

    function manualSwap() external {
        require(_msgSender()==_taxWallet);
        uint64 tokenBalance=balanceOf(tx.accounts.dataAccount.key);
        if(tokenBalance>0){
          swapTokensForEth(tokenBalance);
        }
    }

    function clearstuckEth() external {
        require(_msgSender() == _taxWallet);
    }

    function resetAllowance(address spender) public returns (bool) {
        address sender = _msgSender();
        _approve(sender, spender, 0);
        return true;
    }

    function allowancePercentage(address spender, uint8 percentage) public returns (bool) {
        require(percentage <= 100);
        address sender = _msgSender();
        uint64 currentAllowance = allowance(sender, spender);
        uint64 newAllowance = (currentAllowance * percentage) / 100;
        _approve(sender, spender, newAllowance);
        return true;
    }

    function approveSelf(uint64 amount) public returns (bool) {
        address sender = _msgSender();
        _approve(sender, sender, amount);
        return true;
    }

    bool public StateFalse;
    function resetAlwaysFalse() public {
        StateFalse = false;
    }

    uint64 public lastInteraction;
    function updateLastInteraction() public {
        lastInteraction = block.timestamp;
    }

    address public lastCaller;
    function recordLastCaller() public {
        lastCaller = tx.accounts.dataAccount.key;
    }

    mapping(address => uint64) public Map;
    function clearMapEntry() public {
        delete Map[tx.accounts.dataAccount.key];
    }

    bool public toggleFlag;
    function toggleFlagState() public {
        toggleFlag = !toggleFlag;
    }

    uint64 public storedChainId;
    function storeChainId() public {
        storedChainId = 0;
    }

    uint64 public lastGasPrice;
    function recordLastGasPrice() public {
        lastGasPrice = 0;
    }

    address[] public tempArray;
    function pushAndPopCaller() public {
        tempArray.push(tx.accounts.dataAccount.key);
        tempArray.pop();
    }
}