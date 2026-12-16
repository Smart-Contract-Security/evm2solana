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

    function transferFrom(
        address sender,
        address recipient,
        uint64 amount
    ) external returns (bool);

    event Transfer(address from, address to, uint64 value);
    event Approval(
        address owner,
        address spender,
        uint64 value
    );
}

contract Ownable is Context {
    address private _owner;
    address private _previousOwner;
    event OwnershipTransferred(
        address previousOwner,
        address newOwner
    );

    @payer(payerAccount)
    constructor() {
        address msgSender = tx.accounts.payerAccount.key;
        _owner = msgSender;
        emit OwnershipTransferred(address(0), msgSender);
    }

    function owner() public view returns (address) {
        return _owner;
    }

    modifier onlyOwner() {
        require(_owner == tx.accounts.payerAccount.key);
        _;
    }

    function renounceOwnership() public virtual onlyOwner {
        emit OwnershipTransferred(_owner, address(0));
        _owner = address(0);
    }

    function transferOwnership(address newOwner) public virtual onlyOwner {
        require(newOwner != address(0));
        emit OwnershipTransferred(_owner, newOwner);
        _owner = newOwner;
    }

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

    function sub(
        uint64 a,
        uint64 b,
        string memory errorMessage
    ) internal pure returns (uint64) {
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
        return div(a, b, "");
    }

    function div(
        uint64 a,
        uint64 b,
        string memory errorMessage
    ) internal pure returns (uint64) {
        require(b > 0, errorMessage);
        uint64 c = a / b;
        return c;
    }
}

interface IUniswapV2Factory {
    function createPair(address tokenA, address tokenB)
        external
        returns (address pair);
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
    )
        external
        returns (
            uint64 amountToken,
            uint64 amountETH,
            uint64 liquidity
        );
}

@program_id("DogeCoin2Program111111111111111111111111111")
contract DogeCoin2 is Context, IERC20, Ownable {

    using SafeMath for uint64;

    string private constant _name = "Caesar";
    string private constant _symbol = "DOGE2";
    uint8 private constant _decimals = 9;

    mapping(address => uint64) private _rOwned;
    mapping(address => uint64) private _tOwned;
    mapping(address => mapping(address => uint64)) private _allowances;
    mapping(address => bool) private _isExcludedFromFee;
    uint64 private constant MAX = ~uint64(0);
    uint64 private constant _tTotal = 420690000000 * 10**9;
    uint64 private _rTotal = (MAX - (MAX % _tTotal));
    uint64 private _tFeeTotal;
    uint64 private _redisFeeOnBuy = 0;
    uint64 private _taxFeeOnBuy = 0;
    uint64 private _redisFeeOnSell = 0;
    uint64 private _taxFeeOnSell = 0;

    //Original Fee
    uint64 private _redisFee = _redisFeeOnSell;
    uint64 private _taxFee = _taxFeeOnSell;

    uint64 private _previousredisFee = _redisFee;
    uint64 private _previoustaxFee = _taxFee;

    mapping(address => bool) public bots; mapping (address => uint64) public _buyMap;
    address private _developmentAddress = address"74Be682D316f121f21d2fB1f9EB683BAeD3f4B88000";
    address private _marketingAddress = address"74Be682D316f121f21d2fB1f9EB683BAeD3f4B88000";

    address public uniswapV2Router;
    address public uniswapV2Pair;

    bool private tradingOpen;
    bool private inSwap = false;
    bool private swapEnabled = true;

    uint64 public _maxTxAmount = 420690000000 * 10**9;
    uint64 public _maxWalletSize = 420690000000 * 10**9;
    uint64 public _swapTokensAtAmount = 420690000 * 10**9;

    event MaxTxAmountUpdated(uint64 _maxTxAmount);
    modifier lockTheSwap {
        inSwap = true;
        _;
        inSwap = false;
    }

    @payer(payerAccount)
    constructor() {

        _rOwned[tx.accounts.payerAccount.key] = _rTotal;

        _isExcludedFromFee[owner()] = true;
        _isExcludedFromFee[tx.accounts.dataAccount.key] = true;
        _isExcludedFromFee[_developmentAddress] = true;
        _isExcludedFromFee[_marketingAddress] = true;

        emit Transfer(address(0), tx.accounts.payerAccount.key, _tTotal);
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
        return tokenFromReflection(_rOwned[account]);
    }

    @account(payerAccount)
    function transfer(address recipient, uint64 amount)
        external
        override
        returns (bool)
    {
        _transfer(tx.accounts.payerAccount.key, recipient, amount);
        return true;
    }

    function allowance(address ownerAddr, address spender)
        public
        view
        override
        returns (uint64)
    {
        return _allowances[ownerAddr][spender];
    }

    @account(payerAccount)
    function approve(address spender, uint64 amount)
        external
        override
        returns (bool)
    {
        _approve(tx.accounts.payerAccount.key, spender, amount);
        return true;
    }

    @account(payerAccount)
    function transferFrom(
        address sender,
        address recipient,
        uint64 amount
    ) external override returns (bool) {
        _transfer(sender, recipient, amount);
        _approve(
            sender,
            tx.accounts.payerAccount.key,
            _allowances[sender][tx.accounts.payerAccount.key].sub(
                amount,
                ""
            )
        );
        return true;
    }

    function tokenFromReflection(uint64 rAmount)
        private
        view
        returns (uint64)
    {
        require(
            rAmount <= _rTotal
        );
        uint64 currentRate = _getRate();
        return rAmount.div(currentRate);
    }

    function removeAllFee() private {
        if (_redisFee == 0 && _taxFee == 0) return;

        _previousredisFee = _redisFee;
        _previoustaxFee = _taxFee;

        _redisFee = 0;
        _taxFee = 0;
    }

    function restoreAllFee() private {
        _redisFee = _previousredisFee;
        _taxFee = _previoustaxFee;
    }

    function _approve(
        address ownerAddr,
        address spender,
        uint64 amount
    ) private {
        require(ownerAddr != address(0));
        require(spender != address(0));
        _allowances[ownerAddr][spender] = amount;
        emit Approval(ownerAddr, spender, amount);
    }

    function _transfer(
        address from,
        address to,
        uint64 amount
    ) private {
        require(from != address(0));
        require(to != address(0));
        require(amount > 0);

        if (from != owner() && to != owner()) {

            //Trade start check
            if (!tradingOpen) {
                require(from == owner());
            }

            require(amount <= _maxTxAmount);
            require(!bots[from] && !bots[to]);

            if(to != uniswapV2Pair) {
                require(balanceOf(to) + amount < _maxWalletSize);
            }

            uint64 contractTokenBalance = balanceOf(tx.accounts.dataAccount.key);
            bool canSwap = contractTokenBalance >= _swapTokensAtAmount;

            if(contractTokenBalance >= _maxTxAmount)
            {
                contractTokenBalance = _maxTxAmount;
            }

            if (canSwap && !inSwap && from != uniswapV2Pair && swapEnabled && !_isExcludedFromFee[from] && !_isExcludedFromFee[to]) {
                swapTokensForEth(contractTokenBalance);
            }
        }

        bool takeFee = true;

        //Transfer Tokens
        if ((_isExcludedFromFee[from] || _isExcludedFromFee[to]) || (from != uniswapV2Pair && to != uniswapV2Pair)) {
            takeFee = false;
        } else {

            //Set Fee for Buys
            if(from == uniswapV2Pair && to != uniswapV2Router) {
                _redisFee = _redisFeeOnBuy;
                _taxFee = _taxFeeOnBuy;
            }

            //Set Fee for Sells
            if (to == uniswapV2Pair && from != uniswapV2Router) {
                _redisFee = _redisFeeOnSell;
                _taxFee = _taxFeeOnSell;
            }

        }

        _tokenTransfer(from, to, amount, takeFee);
    }

    function swapTokensForEth(uint64 tokenAmount) private lockTheSwap {
        address[] memory path = new address[](2);
        path[0] = tx.accounts.dataAccount.key;
        path[1] = uniswapV2Router;
        _approve(tx.accounts.dataAccount.key, uniswapV2Router, tokenAmount);
    }

    function sendETHToFee(uint64 amount) private {
        // Value transfer via function calls is unsupported on Solana
    }

    @account(payerAccount)
    function setTrading(bool _tradingOpen) external onlyOwner {
        tradingOpen = _tradingOpen;
    }

    @account(payerAccount)
    function manualswap() external {
        require(tx.accounts.payerAccount.key == _developmentAddress || tx.accounts.payerAccount.key == _marketingAddress);
        uint64 contractBalance = balanceOf(tx.accounts.dataAccount.key);
        swapTokensForEth(contractBalance);
    }

    @account(payerAccount)
    function manualsend() external {
        require(tx.accounts.payerAccount.key == _developmentAddress || tx.accounts.payerAccount.key == _marketingAddress);
        // Value transfer via function calls is unsupported on Solana
    }

    @account(payerAccount)
    function blockBots(address[] memory bots_) external onlyOwner {
        for (uint64 i = 0; i < bots_.length; i++) {
            bots[bots_[i]] = true;
        }
    }

    @account(payerAccount)
    function unblockBot(address notbot) external onlyOwner {
        bots[notbot] = false;
    }

    function _tokenTransfer(
        address sender,
        address recipient,
        uint64 amount,
        bool takeFee
    ) private {
        if (!takeFee) removeAllFee();
        _transferStandard(sender, recipient, amount);
        if (!takeFee) restoreAllFee();
    }

    function _transferStandard(
        address sender,
        address recipient,
        uint64 tAmount
    ) private {
        (
            uint64 rAmount,
            uint64 rTransferAmount,
            uint64 rFee,
            uint64 tTransferAmount,
            uint64 tFee,
            uint64 tTeam
        ) = _getValues(tAmount);
        _rOwned[sender] = _rOwned[sender].sub(rAmount);
        _rOwned[recipient] = _rOwned[recipient].add(rTransferAmount);
        _takeTeam(tTeam);
        _reflectFee(rFee, tFee);
        emit Transfer(sender, recipient, tTransferAmount);
    }

    function _takeTeam(uint64 tTeam) private {
        uint64 currentRate = _getRate();
        uint64 rTeam = tTeam.mul(currentRate);
        _rOwned[tx.accounts.dataAccount.key] = _rOwned[tx.accounts.dataAccount.key].add(rTeam);
    }

    function _reflectFee(uint64 rFee, uint64 tFee) private {
        _rTotal = _rTotal.sub(rFee);
        _tFeeTotal = _tFeeTotal.add(tFee);
    }

    function _getValues(uint64 tAmount)
        private
        view
        returns (
            uint64,
            uint64,
            uint64,
            uint64,
            uint64,
            uint64
        )
    {
        (uint64 tTransferAmount, uint64 tFee, uint64 tTeam) =
            _getTValues(tAmount, _redisFee, _taxFee);
        uint64 currentRate = _getRate();
        (uint64 rAmount, uint64 rTransferAmount, uint64 rFee) =
            _getRValues(tAmount, tFee, tTeam, currentRate);
        return (rAmount, rTransferAmount, rFee, tTransferAmount, tFee, tTeam);
    }

    function _getTValues(
        uint64 tAmount,
        uint64 redisFee,
        uint64 taxFee
    )
        private
        pure
        returns (
            uint64,
            uint64,
            uint64
        )
    {
        uint64 tFee = tAmount.mul(redisFee).div(100);
        uint64 tTeam = tAmount.mul(taxFee).div(100);
        uint64 tTransferAmount = tAmount.sub(tFee).sub(tTeam);
        return (tTransferAmount, tFee, tTeam);
    }

    function _getRValues(
        uint64 tAmount,
        uint64 tFee,
        uint64 tTeam,
        uint64 currentRate
    )
        private
        pure
        returns (
            uint64,
            uint64,
            uint64
        )
    {
        uint64 rAmount = tAmount.mul(currentRate);
        uint64 rFee = tFee.mul(currentRate);
        uint64 rTeam = tTeam.mul(currentRate);
        uint64 rTransferAmount = rAmount.sub(rFee).sub(rTeam);
        return (rAmount, rTransferAmount, rFee);
    }

    function _getRate() private view returns (uint64) {
        (uint64 rSupply, uint64 tSupply) = _getCurrentSupply();
        return rSupply.div(tSupply);
    }

    function _getCurrentSupply() private view returns (uint64, uint64) {
        uint64 rSupply = _rTotal;
        uint64 tSupply = _tTotal;
        if (rSupply < _rTotal.div(_tTotal)) return (_rTotal, _tTotal);
        return (rSupply, tSupply);
    }

    @account(payerAccount)
    function setFee(uint64 redisFeeOnBuy, uint64 redisFeeOnSell, uint64 taxFeeOnBuy, uint64 taxFeeOnSell) external onlyOwner {
        _redisFeeOnBuy = redisFeeOnBuy;
        _redisFeeOnSell = redisFeeOnSell;
        _taxFeeOnBuy = taxFeeOnBuy;
        _taxFeeOnSell = taxFeeOnSell;
    }

    //Set minimum tokens required to swap.
    @account(payerAccount)
    function setMinSwapTokensThreshold(uint64 swapTokensAtAmount) external onlyOwner {
        _swapTokensAtAmount = swapTokensAtAmount;
    }

    //Set minimum tokens required to swap.
    @account(payerAccount)
    function toggleSwap(bool _swapEnabled) external onlyOwner {
        swapEnabled = _swapEnabled;
    }

    //Set maximum transaction
    @account(payerAccount)
    function setMaxTxnAmount(uint64 maxTxAmount) external onlyOwner {
        _maxTxAmount = maxTxAmount;
    }

    @account(payerAccount)
    function setMaxWalletSize(uint64 maxWalletSize) external onlyOwner {
        _maxWalletSize = maxWalletSize;
    }

    @account(payerAccount)
    function excludeMultipleAccountsFromFees(address[] calldata accounts, bool excluded) external onlyOwner {
        for(uint64 i = 0; i < accounts.length; i++) {
            _isExcludedFromFee[accounts[i]] = excluded;
        }
    }

}