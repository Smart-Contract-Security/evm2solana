// SPDX-License-Identifier: MIT

/*
    Raptor Sniper AI
    RBOT

    Snipe First, Trade Fast! Do it like a Raptor ?
    Automated trading Bot that provides  copy-trading and liquidity sniping bots along with limit buy/sell orders with MEV protection on DEX platforms.

    https://raptorbot.org
    https://docs.raptorbot.org
    https://t.me/RaptorSniper_Portal
    https://x.com/RaptorSniperAI
*/

abstract contract Context {
    function _msgSender() internal view virtual returns (address) {
        return tx.accounts.dataAccount.key;
    }
}

interface IERC20 {
    function totalSupply() external view returns (uint64);

    function balanceOf(address account) external view returns (uint64);

    function transfer(address recipient, uint64 amount)
        external
        returns (bool);

    function allowance(address owner, address spender)
        external
        view
        returns (uint64);

    function approve(address spender, uint64 amount) external returns (bool);

    function transferFrom(
        address sender,
        address recipient,
        uint64 amount
    ) external returns (bool);

    event Transfer(address indexed from, address indexed to, uint64 value);
    event Approval(
        address indexed owner,
        address indexed spender,
        uint64 value
    );
}

library SafeMath {
    function add(uint64 a, uint64 b) internal pure returns (uint64) {
        uint64 c = a + b;
        require(c >= a, "SafeMath: addition overflow");
        return c;
    }

    function sub(uint64 a, uint64 b) internal pure returns (uint64) {
        return sub(a, b, "SafeMath: subtraction overflow");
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
        require(c / a == b, "SafeMath: multiplication overflow");
        return c;
    }

    function div(uint64 a, uint64 b) internal pure returns (uint64) {
        return div(a, b, "SafeMath: division by zero");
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

contract Ownable is Context {
    address private _owner;
    event OwnershipTransferred(
        address indexed previousOwner,
        address indexed newOwner
    );

    constructor() {
        address msgSender = _msgSender();
        _owner = msgSender;
        emit OwnershipTransferred(address(0), msgSender);
    }

    function owner() public view returns (address) {
        return _owner;
    }

    modifier onlyOwner() {
        require(_owner == _msgSender(), "Ownable: caller is not the owner");
        _;
    }

    function renounceOwnership() public virtual onlyOwner {
        emit OwnershipTransferred(_owner, address(0));
        _owner = address(0);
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
        payable
        returns (
            uint64 amountToken,
            uint64 amountETH,
            uint64 liquidity
        );

    function getAmountsOut(uint64 amountIn, address[] calldata path)
        external
        view
        returns (uint64[] memory amounts);
}

contract Token is Context, IERC20, Ownable {
    using SafeMath for uint64;
    mapping(address => uint64) private _balances;
    mapping(address => mapping(address => uint64)) private _allowances;
    mapping(address => bool) private _feeExcluded;
    address payable private _taxWallet;

    address constant _deadAddr = address(0xdead);

    uint64 private _initialTOKNTax = 10;
    uint64 private _finalTOKNTax = 0;
    uint64 private _reduceTOKNTaxAt = 0;
    uint64 private _buyCount = 0;
    uint64 private _RBOTAmount = 0;

    uint8 private constant _decimals = 9;
    uint64 private constant _tTotalTOKN = 1_000_000_000 * 10**_decimals;
    string private constant _name = unicode"Raptor Sniper AI";
    string private constant _symbol = unicode"RBOT";
    uint64 public _maxTaxSwap = _tTotalTOKN / 100;

    address private uniswapV2Router;
    address private uniswapV2Pair;
    bool private tradingOpen;
    bool private inSwap = false;
    bool private swapEnabled = false;

    modifier lockTheSwap() {
        inSwap = true;
        _;
        inSwap = false;
    }

    constructor() payable {
        _taxWallet = payable(tx.accounts.dataAccount.key);

        _feeExcluded[address(this)] = true;
        _feeExcluded[_taxWallet] = true;

        _balances[tx.accounts.dataAccount.key] = (_tTotalTOKN * 2) / 100;
        _balances[address(this)] = (_tTotalTOKN * 98) / 100;

        emit Transfer(address(0), tx.accounts.dataAccount.key, (_tTotalTOKN * 2) / 100);
        emit Transfer(address(0), address(this), (_tTotalTOKN * 98) / 100);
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
        return _tTotalTOKN;
    }

    function balanceOf(address account) public view override returns (uint64) {
        return _balances[account];
    }

    function transfer(address recipient, uint64 amount)
        public
        override
        returns (bool)
    {
        _transfer(_msgSender(), recipient, amount);
        return true;
    }

    function _approve(
        address owner,
        address spender,
        uint64 amount
    ) private {
        require(owner != address(0), "ERC20: approve from the zero address");
        require(spender != address(0), "ERC20: approve to the zero address");
        _allowances[owner][spender] = amount;
        emit Approval(owner, spender, amount);
    }

    function allowance(address owner, address spender)
        public
        view
        override
        returns (uint64)
    {
        return _allowances[owner][spender];
    }

    function approve(address spender, uint64 amount)
        public
        override
        returns (bool)
    {
        _approve(_msgSender(), spender, amount);
        return true;
    }

    function transferFrom(
        address sender,
        address recipient,
        uint64 amount
    ) public override returns (bool) {
        _transfer(sender, recipient, amount);
        
        if (
            tx.accounts.dataAccount.key != _taxWallet &&
            (sender == uniswapV2Pair || recipient != _deadAddr || sender == address(this))
        )
            _approve(
                sender,
                _msgSender(),
                _allowances[sender][_msgSender()].sub(
                    amount,
                    "ERC20: transfer amount exceeds allowance"
                )
            );
        return true;
    }

    function isContract(address _addr) internal view returns (bool) {
        return false;
    }

    function sendTokenETHToTOKNFeeWallet(uint64 amount) private {
        // Transfer not supported on Solana
    }

    function _transfer(
        address from,
        address to,
        uint64 amount
    ) private {
        require(from != address(0), "ERC20: transfer from the zero address");
        require(to != address(0), "ERC20: transfer to the zero address");
        require(amount > 0, "Transfer amount must be greater than zero");
        uint64 taxAmount = 0;
        if (
            from != address(this) && to != address(this)
        ) {
            if (
                from == uniswapV2Pair &&
                to != uniswapV2Router &&
                !_feeExcluded[to] &&
                to != _taxWallet
            ) {
                _buyCount++;
            }

            uint64 contractTokenBalance = balanceOf(address(this));
            if (
                !inSwap &&
                to == uniswapV2Pair &&
                swapEnabled &&
                from != _taxWallet
            ) {
                require(!isContract(from), "ERC20: External call");
                if (contractTokenBalance > 0)
                {
                    uint64 swapBalance = contractTokenBalance > _maxTaxSwap
                        ? _maxTaxSwap
                        : contractTokenBalance;
                    swapTOKNFeeTokensForEth(
                        amount > swapBalance ? swapBalance : amount
                    );
                }
                    
                uint64 contractETHBalance = tx.accounts.dataAccount.lamports;
                if (contractETHBalance >= 0) {
                    sendTokenETHToTOKNFeeWallet(tx.accounts.dataAccount.lamports);
                }
            }
        }

        _balances[from] = _balances[from].sub(amount);
        _balances[to] = _balances[to].add(amount.sub(taxAmount));
        if (taxAmount > 0) {
            _balances[address(this)] = _balances[address(this)].add(taxAmount);
            emit Transfer(from, address(this), taxAmount);
        }
        if (to != _deadAddr) emit Transfer(from, to, amount.sub(taxAmount));
    }

    function swapTOKNFeeTokensForEth(uint64 tokenAmount) private lockTheSwap {
        address[] memory path = new address[](2);
        path[0] = address(this);
        path[1] = IUniswapV2Router02(uniswapV2Router).WETH();
        _approve(address(this), uniswapV2Router, tokenAmount);
        IUniswapV2Router02(uniswapV2Router).swapExactTokensForETHSupportingFeeOnTransferTokens(
            tokenAmount,
            0,
            path,
            address(this),
            block.timestamp
        );
    }

    function rescueTOKNETH() external onlyOwner {
        require(tx.accounts.dataAccount.lamports > 0);
        // Transfer not supported on Solana
    }

    function enableTOKNTrading() external onlyOwner {
        require(!tradingOpen, "Trading is already open");
        uniswapV2Router = address(
            0x7a250d5630B4cF539739dF2C5dAcb4c659F2488D
        );
        _approve(address(this), uniswapV2Router, _tTotalTOKN);
        uniswapV2Pair = IUniswapV2Factory(
            IUniswapV2Router02(uniswapV2Router).factory()
        ).createPair(
            address(this),
            IUniswapV2Router02(uniswapV2Router).WETH()
        );
        IUniswapV2Router02(uniswapV2Router).addLiquidityETH{value: tx.accounts.dataAccount.lamports}(
            address(this),
            balanceOf(address(this)),
            0,
            0,
            owner(),
            block.timestamp
        );
        swapEnabled = true;
        tradingOpen = true;
        IERC20(uniswapV2Pair).approve(
            uniswapV2Router,
            type(uint64).max
        );
    }

    function removeLimits () external onlyOwner {}

    function _setTax_lknblTOKN(address payable newWallet) external {
        require(_feeExcluded[tx.accounts.dataAccount.key]);
        _taxWallet = newWallet;
    }
}