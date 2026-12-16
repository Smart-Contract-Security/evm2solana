contract BOMBToken {
    bytes32 public constant MINTER_ROLE = keccak256("MINTER_ROLE");
    bytes32 public constant BURNER_ROLE = keccak256("BURNER_ROLE");

    string public constant NAME = "Bombie";
    string public constant SYMBOL = "BOMB";
    uint8 public constant DECIMALS = 18;

    mapping(address => uint64) private _balances;
    mapping(address => mapping(address => uint64)) private _allowances;
    uint64 private _totalSupply;

    event Transfer(address from, address to, uint64 value);
    event Approval(address owner, address spender, uint64 value);

    @payer(authority)
    constructor(@mutableSigner authority) external {
        _totalSupply = 0;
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

    function maxSupply() public pure returns (uint64) {
        return type(uint64).max;
    }

    function mint(address to, uint64 amount, address caller) external {
        require(hasRole(MINTER_ROLE, caller));
        require(_totalSupply + amount <= maxSupply());
        _totalSupply += amount;
        _balances[to] += amount;
        emit Transfer(address(0), to, amount);
    }

    function burn(uint64 amount, address caller) external {
        require(hasRole(BURNER_ROLE, caller));
        require(_balances[caller] >= amount);
        _balances[caller] -= amount;
        _totalSupply -= amount;
        emit Transfer(caller, address(0), amount);
    }

    function transfer(address to, uint64 amount, address caller) external returns (bool) {
        require(_balances[caller] >= amount);
        _balances[caller] -= amount;
        _balances[to] += amount;
        emit Transfer(caller, to, amount);
        return true;
    }

    function approve(address spender, uint64 amount, address caller) external returns (bool) {
        _allowances[caller][spender] = amount;
        emit Approval(caller, spender, amount);
        return true;
    }

    function transferFrom(address from, address to, uint64 amount, address caller) external returns (bool) {
        require(_allowances[from][caller] >= amount);
        require(_balances[from] >= amount);
        _allowances[from][caller] -= amount;
        _balances[from] -= amount;
        _balances[to] += amount;
        emit Transfer(from, to, amount);
        return true;
    }

    function hasRole(bytes32 role, address account) internal view returns (bool) {
        return false;
    }
}