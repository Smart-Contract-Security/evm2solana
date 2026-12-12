contract WrappedStellarPT {
    string public name;
    string public symbol;
    uint8 private _decimals;
    uint64 public maturity;
    string public stellarPtAddress;
    address public bridge;

    mapping(address => uint64) private _balances;
    mapping(address => mapping(address => uint64)) private _allowances;
    uint64 private _totalSupply;

    bool private _initialized;

    event Transfer(address indexed from, address indexed to, uint64 value);
    event Approval(address indexed owner, address indexed spender, uint64 value);

    modifier onlyBridge() {
        require(tx.accounts.dataAccount.key == bridge, "OnlyBridge");
        _;
    }

    constructor() {}

    function initialize(
        string memory name_,
        string memory symbol_,
        uint8 decimals_,
        uint64 maturity_,
        string memory stellarPtAddress_,
        address bridge_
    ) external {
        require(!_initialized, "Already initialized");
        _initialized = true;
        name = name_;
        symbol = symbol_;
        _decimals = decimals_;
        maturity = maturity_;
        stellarPtAddress = stellarPtAddress_;
        bridge = bridge_;
    }

    function decimals() public view returns (uint8) {
        return _decimals;
    }

    function totalSupply() public view returns (uint64) {
        return _totalSupply;
    }

    function balanceOf(address account) public view returns (uint64) {
        return _balances[account];
    }

    function allowance(address owner, address spender) public view returns (uint64) {
        return _allowances[owner][spender];
    }

    function transfer(address to, uint64 amount) public returns (bool) {
        _transfer(tx.accounts.dataAccount.key, to, amount);
        return true;
    }

    function approve(address spender, uint64 amount) public returns (bool) {
        _approve(tx.accounts.dataAccount.key, spender, amount);
        return true;
    }

    function transferFrom(address from, address to, uint64 amount) public returns (bool) {
        address caller = tx.accounts.dataAccount.key;
        uint64 currentAllowance = _allowances[from][caller];
        require(currentAllowance >= amount, "Insufficient allowance");
        unchecked {
            _approve(from, caller, currentAllowance - amount);
        }
        _transfer(from, to, amount);
        return true;
    }

    function mint(address to, uint64 amount) external onlyBridge {
        _mint(to, amount);
    }

    function burn(address from, uint64 amount) external onlyBridge {
        _burn(from, amount);
    }

    function _transfer(address from, address to, uint64 amount) internal {
        require(from != address(0), "Transfer from zero");
        require(to != address(0), "Transfer to zero");
        uint64 fromBalance = _balances[from];
        require(fromBalance >= amount, "Insufficient balance");
        unchecked {
            _balances[from] = fromBalance - amount;
            _balances[to] += amount;
        }
        emit Transfer(from, to, amount);
    }

    function _mint(address account, uint64 amount) internal {
        require(account != address(0), "Mint to zero");
        _totalSupply += amount;
        _balances[account] += amount;
        emit Transfer(address(0), account, amount);
    }

    function _burn(address account, uint64 amount) internal {
        require(account != address(0), "Burn from zero");
        uint64 accountBalance = _balances[account];
        require(accountBalance >= amount, "Insufficient balance");
        unchecked {
            _balances[account] = accountBalance - amount;
            _totalSupply -= amount;
        }
        emit Transfer(account, address(0), amount);
    }

    function _approve(address owner, address spender, uint64 amount) internal {
        require(owner != address(0), "Approve from zero");
        require(spender != address(0), "Approve to zero");
        _allowances[owner][spender] = amount;
        emit Approval(owner, spender, amount);
    }
}