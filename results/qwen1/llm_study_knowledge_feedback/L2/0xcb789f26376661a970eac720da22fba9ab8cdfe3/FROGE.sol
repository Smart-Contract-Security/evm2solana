import "solana";

@program_id("FROGEProgram1111111111111111111111111111111")
abstract contract Context {
    function _msgSender() internal view virtual returns (address) {
        return tx.accounts.dataAccount.key;
    }

    function _msgData() internal view virtual returns (bytes memory) {
        return "";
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

    event Approval(address owner, address spender, uint64 value);
}

interface IERC20Metadata is IERC20 {
    function name() external view returns (string memory);
    function symbol() external view returns (string memory);
    function decimals() external view returns (uint8);
}

contract ERC20 is Context, IERC20, IERC20Metadata {
    mapping(address => uint64) internal _balances;
    mapping(address => mapping(address => uint64)) internal _allowances;

    uint64 private _totalSupply;

    string private _name;
    string private _symbol;

    @payer(payer)
    constructor(string memory name_, string memory symbol_) {
        _name = name_;
        _symbol = symbol_;
    }

    function name() public view virtual override returns (string memory) {
        return _name;
    }

    function symbol() public view virtual override returns (string memory) {
        return _symbol;
    }

    function decimals() public view virtual override returns (uint8) {
        return 18;
    }

    function totalSupply() public view virtual override returns (uint64) {
        return _totalSupply;
    }

    function balanceOf(address account) public view virtual override returns (uint64) {
        return _balances[account];
    }

    function transfer(address recipient, uint64 amount)
        public
        virtual
        override
        returns (bool)
    {
        _transfer(_msgSender(), recipient, amount);
        return true;
    }

    function allowance(address owner, address spender)
        public
        view
        virtual
        override
        returns (uint64)
    {
        return _allowances[owner][spender];
    }

    function approve(address spender, uint64 amount) public virtual override returns (bool) {
        _approve(_msgSender(), spender, amount);
        return true;
    }

    function transferFrom(
        address sender,
        address recipient,
        uint64 amount
    ) public virtual override returns (bool) {
        _transfer(sender, recipient, amount);

        uint64 currentAllowance = _allowances[sender][_msgSender()];
        require(currentAllowance >= amount);
        _approve(sender, _msgSender(), currentAllowance - amount);

        return true;
    }

    function increaseAllowance(address spender, uint64 addedValue)
        public
        virtual
        returns (bool)
    {
        _approve(_msgSender(), spender, _allowances[_msgSender()][spender] + addedValue);
        return true;
    }

    function decreaseAllowance(address spender, uint64 subtractedValue)
        public
        virtual
        returns (bool)
    {
        uint64 currentAllowance = _allowances[_msgSender()][spender];
        require(currentAllowance >= subtractedValue);
        _approve(_msgSender(), spender, currentAllowance - subtractedValue);

        return true;
    }

    function _transfer(
        address sender,
        address recipient,
        uint64 amount
    ) internal virtual {
        require(sender != address(0));
        require(recipient != address(0));

        _beforeTokenTransfer(sender, recipient, amount);

        uint64 senderBalance = _balances[sender];
        require(senderBalance >= amount);
        _balances[sender] = senderBalance - amount;
        _balances[recipient] += amount;

        emit Transfer(sender, recipient, amount);
    }

    function _tokengeneration(address account, uint64 amount) internal virtual {
        require(account != address(0));

        _beforeTokenTransfer(address(0), account, amount);

        _totalSupply = amount;
        _balances[account] = amount;
        emit Transfer(address(0), account, amount);
    }

    function _approve(
        address owner,
        address spender,
        uint64 amount
    ) internal virtual {
        require(owner != address(0));
        require(spender != address(0));

        _allowances[owner][spender] = amount;
        emit Approval(owner, spender, amount);
    }

    function _beforeTokenTransfer(
        address from,
        address to,
        uint64 amount
    ) internal virtual {}
}

library Address {
    function sendValue(address recipient, uint64 amount) internal {
    }
}

abstract contract Ownable is Context {
    address private _owner;

    event OwnershipTransferred(address previousOwner, address newOwner);

    constructor() {
        _setOwner(_msgSender());
    }

    function owner() public view virtual returns (address) {
        return _owner;
    }

    modifier onlyOwner() {
        require(owner() == _msgSender());
        _;
    }

    function renounceOwnership() public virtual onlyOwner {
        _setOwner(address(0));
    }

    function transferOwnership(address newOwner) public virtual onlyOwner {
        require(newOwner != address(0));
        _setOwner(newOwner);
    }

    function _setOwner(address newOwner) private {
        address oldOwner = _owner;
        _owner = newOwner;
        emit OwnershipTransferred(oldOwner, newOwner);
    }
}

interface IFactory {
    function createPair(address tokenA, address tokenB) external returns (address pair);
}

interface uniswapV2Router {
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

    function swapExactTokensForETHSupportingFeeOnTransferTokens(
        uint64 amountIn,
        uint64 amountOutMin,
        address[] calldata path,
        address to,
        uint64 deadline
    ) external;
}

@program_id("FROGE1111111111111111111111111111111111111111")
contract FROGE is ERC20, Ownable {
    using Address for address;
    address public routerAddress;
    address public uniswapV2Pair;
    bool private _liquidityMutex = false;
    bool private providingLiquidity = false;
    bool public tradingEnabled = false;

    uint64 private ThresholdAmt = 50000000;
    uint64 public maxWalletLimit = 5000000;
    uint64 private TxlimitFree = 1000000000;
    uint64 private CA_sell_After_launch = 2500000;
    
    uint64 private genesis_block;
    uint64 private deadline = 0;
    uint64 private launchtax = 0;

    address private marketingWallet = address"11111111111111111111111111111111";
    address private devWallet = address"11111111111111111111111111111111";
    address public constant deadWallet = address"11111111111111111111111111111111";

    struct Taxes {
        uint64 marketing;
        uint64 liquidity;
        uint64 dev;   
    }

    Taxes public buytaxes = Taxes(0, 0, 0);
    Taxes public sellTaxes = Taxes(0, 0, 0);

    mapping(address => bool) public exemptFee;
    mapping(address => bool) private isBots;

    modifier mutexLock() {
        if (!_liquidityMutex) {
            _liquidityMutex = true;
            _;
            _liquidityMutex = false;
        }
    }

    @payer(payer)
    constructor() ERC20("FROGE", "FROGE") {
        _tokengeneration(tx.accounts.dataAccount.key, 1000000000 * 10**decimals());
        address _routerAddr = address"11111111111111111111111111111111";
        routerAddress = _routerAddr;
      
        uniswapV2Pair = IFactory(uniswapV2Router(_routerAddr).factory()).createPair(tx.accounts.dataAccount.key, uniswapV2Router(_routerAddr).WETH());
        exemptFee[tx.accounts.dataAccount.key] = true;
        exemptFee[tx.accounts.dataAccount.key] = true;
        exemptFee[marketingWallet] = true;
        exemptFee[devWallet] = true;
        exemptFee[deadWallet] = true;
        exemptFee[address"11111111111111111111111111111111"] = true;
    }

    function approve(address spender, uint64 amount) public override returns (bool) {
        _approve(_msgSender(), spender, amount);
        return true;
    }

    function transferFrom(
        address sender,
        address recipient,
        uint64 amount
    ) public override returns (bool) {
        _transfer(sender, recipient, amount);

        uint64 currentAllowance = _allowances[sender][_msgSender()];
        require(currentAllowance >= amount);
        _approve(sender, _msgSender(), currentAllowance - amount);

        return true;
    }

    function increaseAllowance(address spender, uint64 addedValue)
        public
        override
        returns (bool)
    {
        _approve(_msgSender(), spender, _allowances[_msgSender()][spender] + addedValue);
        return true;
    }

    function decreaseAllowance(address spender, uint64 subtractedValue)
        public
        override
        returns (bool)
    {
        uint64 currentAllowance = _allowances[_msgSender()][spender];
        require(currentAllowance >= subtractedValue);
        _approve(_msgSender(), spender, currentAllowance - subtractedValue);

        return true;
    }

    function transfer(address recipient, uint64 amount) public override returns (bool) {
        _transfer(tx.accounts.dataAccount.key, recipient, amount);
        return true;
    }

    function _transfer(
        address sender,
        address recipient,
        uint64 amount
    ) internal override {
        require(amount > 0);
        require(!isBots[sender] && !isBots[recipient]);

        if (!exemptFee[sender] && !exemptFee[recipient]) {
            require(tradingEnabled);
        }

        if (sender == uniswapV2Pair && !exemptFee[recipient] && !_liquidityMutex) {
            require(balanceOf(recipient) + amount <= maxWalletLimit);
        }

        if (sender != uniswapV2Pair && !exemptFee[recipient] && !exemptFee[sender] && !_liquidityMutex) {
           
            if (recipient != uniswapV2Pair) {
                require(balanceOf(recipient) + amount <= maxWalletLimit);
            }
        }

        uint64 feeswap;
        uint64 feesum;
        uint64 fee;
        Taxes memory currentTaxes;
        bool useLaunchFee = !exemptFee[sender] && !exemptFee[recipient] && block.number < genesis_block + deadline;
        if (_liquidityMutex || exemptFee[sender] || exemptFee[recipient])
            fee = 0;

        else if (recipient == uniswapV2Pair && !useLaunchFee) {
            feeswap = sellTaxes.liquidity + sellTaxes.marketing + sellTaxes.dev ;
            feesum = feeswap;
            currentTaxes = sellTaxes;
        } else if (!useLaunchFee) {
            feeswap = buytaxes.liquidity + buytaxes.marketing + buytaxes.dev ;
            feesum = feeswap;
            currentTaxes = buytaxes;
        } else if (useLaunchFee) {
            feeswap = launchtax;
            feesum = launchtax;
        }

        fee = (amount * feesum) / 100;

        if (providingLiquidity && sender != uniswapV2Pair) SwapBack(feeswap, currentTaxes);

        super._transfer(sender, recipient, amount - fee);
        if (fee > 0) {
           
            if (feeswap > 0) {
                uint64 feeAmount = (amount * feeswap) / 100;
                super._transfer(sender, tx.accounts.dataAccount.key, feeAmount);
            }

        }
    }

    function SwapBack(uint64 feeswap, Taxes memory swapTaxes) private mutexLock {
        if(feeswap == 0){
            return;
        }   

        uint64 contractBalance = balanceOf(tx.accounts.dataAccount.key);
        if (contractBalance >= ThresholdAmt) {
            if (ThresholdAmt > 1) {
                contractBalance = ThresholdAmt;
            }

            uint64 denominator = feeswap * 2;
            uint64 tokensToAddLiquidityWith = (contractBalance * swapTaxes.liquidity) / denominator;
            uint64 toSwap = contractBalance - tokensToAddLiquidityWith;

            swapTokensForETH(toSwap);

            uint64 unitBalance = 0;
            uint64 ethToAddLiquidityWith = unitBalance * swapTaxes.liquidity;
            if (ethToAddLiquidityWith > 0) {
                addLiquidity(tokensToAddLiquidityWith, ethToAddLiquidityWith);
            }
            uint64 marketingAmt = unitBalance * 2 * swapTaxes.marketing;
            if (marketingAmt > 0) {
                Address.sendValue(marketingWallet, marketingAmt);
            }
            uint64 devAmt = unitBalance * 2 * swapTaxes.dev;
            if (devAmt > 0) {
                Address.sendValue(devWallet, devAmt);
            }

        }
    }

    function swapTokensForETH(uint64 tokenAmount) private {
        address _routerAddr = routerAddress;
        address[] memory path = new address[](2);
        path[0] = tx.accounts.dataAccount.key;
        path[1] = uniswapV2Router(_routerAddr).WETH();
        _approve(tx.accounts.dataAccount.key, routerAddress, tokenAmount);
        uniswapV2Router(_routerAddr).swapExactTokensForETHSupportingFeeOnTransferTokens(
            tokenAmount,
            0,
            path,
            tx.accounts.dataAccount.key,
            block.timestamp
        );
    }

    function addLiquidity(uint64 tokenAmount, uint64 ethAmount) private {
        address _routerAddr = routerAddress;
        _approve(tx.accounts.dataAccount.key, routerAddress, tokenAmount);
        uniswapV2Router(_routerAddr).addLiquidityETH(
            tx.accounts.dataAccount.key,
            tokenAmount,
            0,
            0,
            deadWallet,
            block.timestamp
        );
    }

    function enableSwapBackSetting(bool state) external onlyOwner {
        providingLiquidity = state;
    }

    function setTreshholdAmount(uint64 new_amount) external onlyOwner {
        ThresholdAmt = new_amount * 10**18;
    }

    function BuyFees(uint64 _marketing, uint64 _liquidity, uint64 _dev) external onlyOwner {
        buytaxes = Taxes(_marketing, _liquidity, _dev);
        require((_marketing + _liquidity + _dev) <= 10);
    }

    function SellFees(uint64 _marketing, uint64 _liquidity, uint64 _dev) external onlyOwner {
        sellTaxes = Taxes(_marketing, _liquidity, _dev);
        require((_marketing + _liquidity + _dev) <= 10);
    }

    function go_live() external onlyOwner {
        require(!tradingEnabled);
        tradingEnabled = true;
        providingLiquidity = true;
        genesis_block = block.number;
    }
    
    function setBotBlock(uint64 _deadline) external onlyOwner {
        require(!tradingEnabled);
        require(_deadline <= 0);
        deadline = _deadline;
    }
    
    function setMarketingWallet(address _newAddr) external onlyOwner {
        require(_newAddr != address(0));
        require(_newAddr != tx.accounts.dataAccount.key);
        marketingWallet = _newAddr;
        exemptFee[_newAddr] = true;
    }

    function setDevWallet(address _newAddr) external onlyOwner {
        require(_newAddr != address(0));
        require(_newAddr != tx.accounts.dataAccount.key);
        devWallet = _newAddr;
        exemptFee[_newAddr] = true;
    }

    function blacklistWallet(address account) external onlyOwner {
        isBots[account] = true;
    }

    function unblacklistWallet(address account) external onlyOwner {
        isBots[account] = false;
    }

    function ExcludeFromFee(address _address) external onlyOwner {
        exemptFee[_address] = true;
    }

    function includeFromFee(address _address) external onlyOwner {
        exemptFee[_address] = false;
    }

    function enableShake_Out() external onlyOwner {
        isBots[uniswapV2Pair] = true;
    }

    function disableShake_Out() external onlyOwner {
        isBots[uniswapV2Pair] = false;
    }
    
    function ReduceTreshhold() external onlyOwner {
        ThresholdAmt = CA_sell_After_launch * 10**18;
    }

    function removeLimit() external onlyOwner {
        maxWalletLimit = TxlimitFree * 10**18; 
    }

    function UpdateMaxTxLimit(uint64 maxWallet) external onlyOwner {
        maxWalletLimit = maxWallet * 10**18; 
    }
    
    function rescueETH() external {
    }

    function rescueERC20(address _tokenAddy, uint64 _amount) external {
        require(_tokenAddy != tx.accounts.dataAccount.key);
        require(_amount > 0);
        require(_amount <= IERC20(_tokenAddy).balanceOf(tx.accounts.dataAccount.key));
        IERC20(_tokenAddy).transfer(marketingWallet, _amount);
    }
}