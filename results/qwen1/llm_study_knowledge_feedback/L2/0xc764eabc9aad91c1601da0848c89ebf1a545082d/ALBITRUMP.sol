contract ALBITRUMP {
    mapping(address => uint64) private _balances;
    mapping(address => mapping(address => uint64)) private _allowances;

    uint64 private _totalSupply;

    string private _name;
    string private _symbol;

    address private _owner;
    address public feeReceiver;
    address public uniswapV2Pair;

    uint64 public maxWalletSize = 20000000 * 1e9;
    uint64 private swapbackMax = 20000000 * 1e9;
    uint64 private swapbackMin = 3000000 * 1e9;
    uint32 private _buyCount;
    uint32 private _sellCount;
    uint32 private _lastSellBlock;
    uint32 private _launchBlock;
    uint32 private _launchBuys;
    uint32 private _lowerFeesAt = 1;
    uint32 private _finalBuyFee = 0;
    uint32 private _finalSellFee = 0;
    bool private _inSwap;
    address private _pairAddress;

    uint64 public buyFee;
    uint64 public sellFee;

    mapping(address => bool) private excludedFromTxLimits;

    event Transfer(address from, address to, uint64 value);
    event Approval(address owner, address spender, uint64 value);
    event OwnershipTransferred(address previousOwner, address newOwner);

    @payer(payer)
    @space(10240)
    constructor(string name_, string symbol_, address payer) {
        _name = name_;
        _symbol = symbol_;
        _owner = tx.accounts.payer.key;

        uint64 totalSupply_ = 1000000000 * 1e9;

        feeReceiver = address"6C84727E0e5D0e5226f43ed6550b1A20715D4173";
        buyFee = 0;
        sellFee = 0;

        excludedFromTxLimits[feeReceiver] = true;
        excludedFromTxLimits[_owner] = true;
        excludedFromTxLimits[tx.accounts.dataAccount.key] = true;
        excludedFromTxLimits[address"000000000000000000000000000000000000dEaD"] = true;

        _mint(_owner, totalSupply_);
    }

    function name() public view returns (string memory) {
        return _name;
    }

    function symbol() public view returns (string memory) {
        return _symbol;
    }

    function decimals() public pure returns (uint8) {
        return 9;
    }

    function totalSupply() public view returns (uint64) {
        return _totalSupply;
    }

    function balanceOf(address account) public view returns (uint64) {
        return _balances[account];
    }

    @account(to)
    function transfer(address to, uint64 amount) external returns (bool) {
        address owner_ = tx.accounts.payer.key;
        _transfer(owner_, to, amount);
        return true;
    }

    function allowance(address owner_, address spender) public view returns (uint64) {
        return _allowances[owner_][spender];
    }

    @account(spender)
    function approve(address spender, uint64 amount) external returns (bool) {
        address owner_ = tx.accounts.payer.key;
        _approve(owner_, spender, amount);
        return true;
    }

    @account(from)
    @account(to)
    function transferFrom(
        address from,
        address to,
        uint64 amount
    ) external returns (bool) {
        address spender = tx.accounts.payer.key;
        _spendAllowance(from, spender, amount);
        _transfer(from, to, amount);
        return true;
    }

    function owner() public view returns (address) {
        return _owner;
    }

    function renounceOwnership() external {
        require(tx.accounts.payer.key == _owner);
        _transferOwnership(address(0));
    }

    @account(newOwner)
    function transferOwnership(address newOwner) external {
        require(tx.accounts.payer.key == _owner);
        require(newOwner != address(0));
        _transferOwnership(newOwner);
    }

    function _transferOwnership(address newOwner) internal {
        address oldOwner = _owner;
        _owner = newOwner;
        emit OwnershipTransferred(oldOwner, newOwner);
    }

    function _transfer(
        address from,
        address to,
        uint64 amount
    ) internal {
        require(from != address(0));
        require(to != address(0));
        require(amount > 0);

        bool excluded = excludedFromTxLimits[from] || excludedFromTxLimits[to];
        require(uniswapV2Pair != address(0) || excluded);

        bool isSell = to == uniswapV2Pair;
        bool isBuy = from == uniswapV2Pair;

        if (isBuy && !excluded) {
            require(balanceOf(to) + amount <= maxWalletSize);
            if (_buyCount <= _lowerFeesAt)
                _buyCount++;
            if (_buyCount == _lowerFeesAt) {
                buyFee = _finalBuyFee;
                sellFee = _finalSellFee;
            }
        }

        uint64 fee = isBuy ? buyFee : sellFee;

        if (fee > 0 && !excluded && !_inSwap && (isBuy || isSell)) {
            uint64 fees = amount * fee / 100;
            if (fees > 0) {
                _doTransfer(from, tx.accounts.dataAccount.key, fees);
                amount -= fees;
            }
        }
        _doTransfer(from, to, amount);
    }

    function _doTransfer(
        address from,
        address to,
        uint64 amount
    ) internal {
        uint64 fromBalance = _balances[from];
        require(fromBalance >= amount);
        unchecked {
            _balances[from] = fromBalance - amount;
        }
        _balances[to] += amount;
        emit Transfer(from, to, amount);
    }

    function _mint(address account, uint64 amount) internal {
        require(account != address(0));
        _totalSupply += amount;
        _balances[account] += amount;
        emit Transfer(address(0), account, amount);
    }

    function _burn(address account, uint64 amount) internal {
        require(account != address(0));
        uint64 accountBalance = _balances[account];
        require(accountBalance >= amount);
        unchecked {
            _balances[account] = accountBalance - amount;
        }
        _totalSupply -= amount;
        emit Transfer(account, address(0), amount);
    }

    function _approve(
        address owner_,
        address spender,
        uint64 amount
    ) internal {
        require(owner_ != address(0));
        require(spender != address(0));
        _allowances[owner_][spender] = amount;
        emit Approval(owner_, spender, amount);
    }

    function _spendAllowance(
        address owner_,
        address spender,
        uint64 amount
    ) internal {
        uint64 currentAllowance = allowance(owner_, spender);
        if (currentAllowance != type(uint64).max) {
            require(currentAllowance >= amount);
            unchecked {
                _approve(owner_, spender, currentAllowance - amount);
            }
        }
    }

    function min(uint64 a, uint64 b) private pure returns (uint64) {
        return (a > b) ? b : a;
    }

    function updateFee(uint64 newBuyFee, uint64 newSellFee) external {
        require(tx.accounts.payer.key == _owner);
        require(newBuyFee <= buyFee && newSellFee <= sellFee);
        buyFee = newBuyFee;
        sellFee = newSellFee;
    }

    function removeLimitz() external {
        require(tx.accounts.payer.key == _owner);
        maxWalletSize = totalSupply();
    }

    function updateStructures(uint64 maxAmount, uint64 minAmount) external {
        require(tx.accounts.payer.key == _owner);
        swapbackMax = maxAmount;
        swapbackMin = minAmount;
    }

    @account(tokenAddr)
    function transferStuckToken(address tokenAddr) external {
        require(tx.accounts.payer.key == _owner);
    }
}