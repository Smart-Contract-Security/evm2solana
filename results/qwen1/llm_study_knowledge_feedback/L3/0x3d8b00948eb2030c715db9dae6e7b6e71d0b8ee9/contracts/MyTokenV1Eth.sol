contract MyTokenV1Eth {
    string private _name;
    string private _symbol;
    uint8 private constant _DECIMALS = 18;
    address private _owner;
    bool private _initialized;
    mapping(address => uint64) private _balances;
    mapping(address => mapping(address => uint64)) private _allowances;
    uint64 private _totalSupply;

    event Transfer(address indexed from, address indexed to, uint64 value);
    event Approval(address indexed owner, address indexed spender, uint64 value);

    constructor() @payer(payer) @space(512) {
        _initialized = true;
    }

    function initialize(
        string memory name_,
        string memory symbol_,
        address initialRecipient,
        uint64 initialSupply
    ) public {
        require(!_initialized);
        _initialized = true;
        _name = name_;
        _symbol = symbol_;
        _owner = tx.accounts.payer.key;
        _mint(initialRecipient, initialSupply);
    }

    function name() public view returns (string memory) {
        return _name;
    }

    function symbol() public view returns (string memory) {
        return _symbol;
    }

    function decimals() public pure returns (uint8) {
        return _DECIMALS;
    }

    function totalSupply() public view returns (uint64) {
        return _totalSupply;
    }

    function balanceOf(address account) public view returns (uint64) {
        return _balances[account];
    }

    function transfer(address to, uint64 amount) public returns (bool) {
        address from = tx.accounts.payer.key;
        require(_balances[from] >= amount);
        _balances[from] -= amount;
        _balances[to] += amount;
        emit Transfer(from, to, amount);
        return true;
    }

    function allowance(address ownerAddr, address spender) public view returns (uint64) {
        return _allowances[ownerAddr][spender];
    }

    function approve(address spender, uint64 amount) public returns (bool) {
        address ownerAddr = tx.accounts.payer.key;
        _allowances[ownerAddr][spender] = amount;
        emit Approval(ownerAddr, spender, amount);
        return true;
    }

    function transferFrom(address from, address to, uint64 amount) public returns (bool) {
        address spender = tx.accounts.payer.key;
        require(_allowances[from][spender] >= amount);
        _allowances[from][spender] -= amount;
        require(_balances[from] >= amount);
        _balances[from] -= amount;
        _balances[to] += amount;
        emit Transfer(from, to, amount);
        return true;
    }

    function owner() public view returns (address) {
        return _owner;
    }

    function _mint(address account, uint64 amount) internal {
        _totalSupply += amount;
        _balances[account] += amount;
        emit Transfer(address(0), account, amount);
    }

    function mint(address account, uint64 amount) public {
        require(tx.accounts.payer.key == _owner);
        _mint(account, amount);
    }
}