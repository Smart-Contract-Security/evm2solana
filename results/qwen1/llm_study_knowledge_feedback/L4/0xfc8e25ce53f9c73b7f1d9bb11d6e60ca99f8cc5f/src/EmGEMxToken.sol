contract EmGEMxToken {
    bytes32 public constant MINTER_ROLE = keccak256("MINTER_ROLE");
    bytes32 public constant ESU_PER_TOKEN_MODIFIER_ROLE = keccak256("ESU_PER_TOKEN_MODIFIER_ROLE");
    bytes32 public constant PAUSER_ROLE = keccak256("PAUSER_ROLE");
    bytes32 public constant FREEZER_ROLE = keccak256("FREEZER_ROLE");
    bytes32 public constant LIMITER_ROLE = keccak256("LIMITER_ROLE");
    bytes32 public constant REDEEMER_ROLE = keccak256("REDEEMER_ROLE");
    bytes32 public constant DEFAULT_ADMIN_ROLE = 0x00;

    uint64 public constant PARENT_CHAIN_ID = 43114;

    address private oracleAddress;
    address private redeemAddress;
    address private admin;

    uint64 private esuPerTokenValue;
    uint64 private esuPerTokenPrecision;

    string private _name;
    string private _symbol;
    uint64 private _totalSupply;
    bool private _paused;

    mapping(address => uint64) private _balances;
    mapping(address => mapping(address => uint64)) private _allowances;
    mapping(address => bool) private _frozen;
    mapping(address => bool) private _blocked;
    mapping(address => mapping(bytes32 => bool)) private _roles;

    event EsuPerTokenChanged(uint64 value, uint64 precision);
    event OracleAddressChanged(address oldAddress, address newAddress);
    event RedeemAddressChanged(address oldAddress, address newAddress);
    event Transfer(address indexed from, address indexed to, uint64 value);
    event Approval(address indexed owner, address indexed spender, uint64 value);
    event Paused(address account);
    event Unpaused(address account);

    modifier onlyRole(bytes32 role) {
        require(_roles[tx.accounts.payer.key][role], "unauthorized");
        _;
    }

    modifier onlyParentChain() {
        require(false, "parent chain only");
        _;
    }

    modifier whenNotPaused() {
        require(!_paused, "paused");
        _;
    }

    @payer(payer)
    @space(8192)
    constructor(@mutableSigner payer address) {
        admin = payer;
        _roles[payer][DEFAULT_ADMIN_ROLE] = true;
        _roles[payer][MINTER_ROLE] = true;
        _roles[payer][ESU_PER_TOKEN_MODIFIER_ROLE] = true;
        _roles[payer][PAUSER_ROLE] = true;
        _roles[payer][FREEZER_ROLE] = true;
        _roles[payer][LIMITER_ROLE] = true;
        _roles[payer][REDEEMER_ROLE] = true;
        esuPerTokenValue = 1;
        esuPerTokenPrecision = 100;
    }

    function initialize(address oracleAddr, string memory tokenName, string memory tokenSymbol) public {
        require(oracleAddr != address(0), "zero address");
        oracleAddress = oracleAddr;
        _name = tokenName;
        _symbol = tokenSymbol;
    }

    function mint(address account, uint64 value) external onlyRole(MINTER_ROLE) {
        _mint(account, value);
    }

    function burn(uint64 value) public onlyRole(MINTER_ROLE) whenNotPaused {
        _burn(tx.accounts.payer.key, value);
    }

    function burnFrom(address account, uint64 value) public onlyRole(MINTER_ROLE) whenNotPaused {
        _spendAllowance(account, tx.accounts.payer.key, value);
        _burn(account, value);
    }

    function redeem(uint64 value) external onlyRole(REDEEMER_ROLE) onlyParentChain {
        require(redeemAddress != address(0), "redeem not set");
        _burn(redeemAddress, value);
    }

    function pause() external onlyRole(PAUSER_ROLE) {
        _paused = true;
        emit Paused(tx.accounts.payer.key);
    }

    function unpause() external onlyRole(PAUSER_ROLE) {
        _paused = false;
        emit Unpaused(tx.accounts.payer.key);
    }

    function blockUser(address user) external onlyRole(LIMITER_ROLE) {
        _blocked[user] = true;
    }

    function unblockUser(address user) external onlyRole(LIMITER_ROLE) {
        _blocked[user] = false;
    }

    function getOracleAddress() external view returns (address) {
        return oracleAddress;
    }

    function setOracleAddress(address newAddress) external onlyRole(DEFAULT_ADMIN_ROLE) onlyParentChain {
        require(newAddress != address(0), "zero address");
        emit OracleAddressChanged(oracleAddress, newAddress);
        oracleAddress = newAddress;
    }

    function getRedeemAddress() external view returns (address) {
        return redeemAddress;
    }

    function setRedeemAddress(address newAddress) external onlyRole(DEFAULT_ADMIN_ROLE) onlyParentChain {
        require(newAddress != address(0), "zero address");
        emit RedeemAddressChanged(redeemAddress, newAddress);
        redeemAddress = newAddress;
    }

    function getEsuPerToken() external view returns (uint64, uint64) {
        return (esuPerTokenValue, esuPerTokenPrecision);
    }

    function setEsuPerToken(uint64 value, uint64 precision) external onlyRole(ESU_PER_TOKEN_MODIFIER_ROLE) onlyParentChain {
        esuPerTokenValue = value;
        esuPerTokenPrecision = precision;
        emit EsuPerTokenChanged(value, precision);
    }

    function decimals() public pure returns (uint8) {
        return 8;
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

    function allowance(address owner, address spender) public view returns (uint64) {
        return _allowances[owner][spender];
    }

    function transfer(address to, uint64 amount) public whenNotPaused returns (bool) {
        _transfer(tx.accounts.payer.key, to, amount);
        return true;
    }

    function approve(address spender, uint64 amount) public whenNotPaused returns (bool) {
        _approve(tx.accounts.payer.key, spender, amount);
        return true;
    }

    function transferFrom(address from, address to, uint64 amount) public whenNotPaused returns (bool) {
        _spendAllowance(from, tx.accounts.payer.key, amount);
        _transfer(from, to, amount);
        return true;
    }

    function getMaxSupply() public view returns (uint64) {
        return type(uint64).max;
    }

    function hasRole(bytes32 role, address account) public view returns (bool) {
        return _roles[account][role];
    }

    function isFrozen(address account) public view returns (bool) {
        return _frozen[account];
    }

    function isBlocked(address account) public view returns (bool) {
        return _blocked[account];
    }

    function freezeAccount(address account) external onlyRole(FREEZER_ROLE) {
        _frozen[account] = true;
    }

    function unfreezeAccount(address account) external onlyRole(FREEZER_ROLE) {
        _frozen[account] = false;
    }

    function _transfer(address from, address to, uint64 amount) internal {
        require(from != address(0), "zero from");
        require(to != address(0), "zero to");
        require(!_frozen[from], "frozen");
        require(!_blocked[from], "blocked");
        require(!_blocked[to], "blocked");
        require(_balances[from] >= amount, "insufficient");
        _balances[from] -= amount;
        _balances[to] += amount;
        emit Transfer(from, to, amount);
    }

    function _mint(address account, uint64 amount) internal {
        require(account != address(0), "zero address");
        _totalSupply += amount;
        _balances[account] += amount;
        emit Transfer(address(0), account, amount);
    }

    function _burn(address account, uint64 amount) internal {
        require(account != address(0), "zero address");
        require(_balances[account] >= amount, "insufficient");
        _balances[account] -= amount;
        _totalSupply -= amount;
        emit Transfer(account, address(0), amount);
    }

    function _approve(address owner, address spender, uint64 amount) internal {
        require(owner != address(0), "zero owner");
        require(spender != address(0), "zero spender");
        _allowances[owner][spender] = amount;
        emit Approval(owner, spender, amount);
    }

    function _spendAllowance(address owner, address spender, uint64 amount) internal {
        uint64 current = _allowances[owner][spender];
        if (current != type(uint64).max) {
            require(current >= amount, "allowance exceeded");
            unchecked {
                _approve(owner, spender, current - amount);
            }
        }
    }
}