contract HypERC20 {
    uint8 private _decimals;
    uint64 private _scaleNumerator;
    uint64 private _scaleDenominator;
    address private _mailbox;

    string private _name;
    string private _symbol;
    uint64 private _totalSupply;
    mapping(address => uint64) private _balances;
    mapping(address => mapping(address => uint64)) private _allowances;

    address private _hook;
    address private _interchainSecurityModule;
    address private _owner;
    bool private _initialized;

    constructor(
        uint8 __decimals,
        uint64 _scaleNum,
        uint64 _scaleDenom,
        address _mb
    ) {
        _decimals = __decimals;
        _scaleNumerator = _scaleNum;
        _scaleDenominator = _scaleDenom;
        _mailbox = _mb;
    }

    function initialize(
        uint64 totalSupply,
        string memory tokenName,
        string memory tokenSymbol,
        address hookAddr,
        address ismAddr,
        address ownerAddr,
        address deployer
    ) public {
        require(!_initialized);
        _name = tokenName;
        _symbol = tokenSymbol;
        _mint(deployer, totalSupply);
        _hook = hookAddr;
        _interchainSecurityModule = ismAddr;
        _owner = ownerAddr;
        _initialized = true;
    }

    function decimals() public view returns (uint8) {
        return _decimals;
    }

    function name() public view returns (string memory) {
        return _name;
    }

    function symbol() public view returns (string memory) {
        return _symbol;
    }

    function totalSupply() public view returns (uint64) {
        return _totalSupply;
    }

    function balanceOf(address account) public view returns (uint64) {
        return _balances[account];
    }

    function token() public view returns (address) {
        return tx.accounts.dataAccount.key;
    }

    function transfer(address to, uint64 amount) public returns (bool) {
        _transfer(tx.accounts.signer.key, to, amount);
        return true;
    }

    function approve(address spender, uint64 amount) public returns (bool) {
        _allowances[tx.accounts.signer.key][spender] = amount;
        return true;
    }

    function allowance(address ownerAddr, address spender) public view returns (uint64) {
        return _allowances[ownerAddr][spender];
    }

    function transferFrom(address from, address to, uint64 amount) public returns (bool) {
        address sender = tx.accounts.signer.key;
        uint64 currentAllowance = _allowances[from][sender];
        require(currentAllowance >= amount);
        _allowances[from][sender] = currentAllowance - amount;
        _transfer(from, to, amount);
        return true;
    }

    function _transfer(address from, address to, uint64 amount) internal {
        require(_balances[from] >= amount);
        _balances[from] -= amount;
        _balances[to] += amount;
    }

    function _mint(address account, uint64 amount) internal {
        _totalSupply += amount;
        _balances[account] += amount;
    }

    function _burn(address account, uint64 amount) internal {
        require(_balances[account] >= amount);
        _balances[account] -= amount;
        _totalSupply -= amount;
    }

    function _transferFromSender(uint64 _amount) internal virtual {
        _burn(tx.accounts.signer.key, _amount);
    }

    function _transferTo(address _recipient, uint64 _amount) internal {
        _mint(_recipient, _amount);
    }
}