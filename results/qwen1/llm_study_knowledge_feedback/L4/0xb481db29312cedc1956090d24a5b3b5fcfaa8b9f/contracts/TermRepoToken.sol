contract TermRepoToken {
    bytes32 public constant ADMIN_ROLE = keccak256("ADMIN_ROLE");
    bytes32 public constant DEVOPS_ROLE = keccak256("DEVOPS_ROLE");
    bytes32 public constant MINTER_ROLE = keccak256("MINTER_ROLE");
    bytes32 public constant BURNER_ROLE = keccak256("BURNER_ROLE");
    bytes32 public constant INITIALIZER_ROLE = keccak256("INITIALIZER_ROLE");

    uint8 internal decimalPlaces;
    bool internal termContractPaired;
    bool public mintingPaused;
    bool public burningPaused;
    uint64 public redemptionValue;
    bytes32 public termRepoId;
    uint64 public mintExposureCap;
    address public purchaseToken;
    address public termRepoCollateralManager;
    address public termRepoServicer;
    address internal emitter;

    string private _name;
    string private _symbol;
    uint64 private _totalSupply;
    mapping(address => uint64) private _balances;
    mapping(address => mapping(address => uint64)) private _allowances;
    mapping(bytes32 => mapping(address => bool)) private _roles;

    event Transfer(address from, address to, uint64 value);
    event Approval(address owner, address spender, uint64 value);

    modifier onlyRole(bytes32 role) {
        require(_roles[role][tx.accounts.dataAccount.key], "unauthorized");
        _;
    }

    modifier whileMintingNotPaused() {
        require(!mintingPaused, "minting paused");
        _;
    }

    modifier whileBurningNotPaused() {
        require(!burningPaused, "burning paused");
        _;
    }

    modifier notTermContractPaired() {
        require(!termContractPaired, "already paired");
        termContractPaired = true;
        _;
    }

    @payer(payer)
    @space(1024)
    constructor(@mutableSigner address payer) {}

    function initialize(
        string calldata termRepoId_,
        string calldata name_,
        string calldata symbol_,
        uint8 decimalPlaces_,
        uint64 redemptionValue_,
        uint64 mintExposureCap_,
        address termInitializer_
    ) external {
        _name = name_;
        _symbol = symbol_;
        decimalPlaces = decimalPlaces_;
        redemptionValue = redemptionValue_;
        mintExposureCap = mintExposureCap_;
        mintingPaused = false;
        termContractPaired = false;
        termRepoId = keccak256(abi.encodePacked(termRepoId_));
        _grantRole(INITIALIZER_ROLE, termInitializer_);
    }

    function pairTermContracts(
        address termRepoServicer_,
        address emitter_,
        address devopsMultisig_,
        address adminWallet_
    ) external onlyRole(INITIALIZER_ROLE) notTermContractPaired {
        emitter = emitter_;
        termRepoServicer = termRepoServicer_;
        _grantRole(ADMIN_ROLE, adminWallet_);
        _grantRole(MINTER_ROLE, termRepoServicer_);
        _grantRole(BURNER_ROLE, termRepoServicer_);
        _grantRole(DEVOPS_ROLE, devopsMultisig_);
    }

    function resetMintExposureCap(
        uint64 mintExposureCap_
    ) external onlyRole(ADMIN_ROLE) {
        mintExposureCap = mintExposureCap_;
    }

    function totalRedemptionValue() external view returns (uint64) {
        return _totalSupply * redemptionValue / 1e18;
    }

    function burn(
        address account,
        uint64 amount
    ) external onlyRole(BURNER_ROLE) whileBurningNotPaused {
        _burn(account, amount);
        mintExposureCap += amount;
    }

    function burnAndReturnValue(
        address account,
        uint64 amount
    )
        external
        onlyRole(BURNER_ROLE)
        whileBurningNotPaused
        returns (uint64)
    {
        _burn(account, amount);
        mintExposureCap += amount;
        uint64 valueBurned = amount * redemptionValue / 1e18;
        return valueBurned;
    }

    function mintRedemptionValue(
        address account,
        uint64 redemptionAmount
    )
        external
        whileMintingNotPaused
        onlyRole(MINTER_ROLE)
        returns (uint64)
    {
        uint64 numTokens = redemptionAmount * 1e18 / redemptionValue;
        _mint(account, numTokens);
        return numTokens;
    }

    function mintTokens(
        address account,
        uint64 numTokens
    )
        external
        whileMintingNotPaused
        onlyRole(MINTER_ROLE)
        returns (uint64)
    {
        _mint(account, numTokens);
        uint64 redemptionValueMinted = numTokens * redemptionValue / 1e18;
        return redemptionValueMinted;
    }

    function decrementMintExposureCap(
        uint64 supplyMinted
    ) external onlyRole(MINTER_ROLE) {
        require(supplyMinted <= mintExposureCap, "cap exceeded");
        mintExposureCap -= supplyMinted;
    }

    function decimals() public view virtual returns (uint8) {
        return decimalPlaces;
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

    function transfer(address to, uint64 amount) public returns (bool) {
        _transfer(tx.accounts.dataAccount.key, to, amount);
        return true;
    }

    function allowance(address owner, address spender) public view returns (uint64) {
        return _allowances[owner][spender];
    }

    function approve(address spender, uint64 amount) public returns (bool) {
        _approve(tx.accounts.dataAccount.key, spender, amount);
        return true;
    }

    function transferFrom(address from, address to, uint64 amount) public returns (bool) {
        address spender = tx.accounts.dataAccount.key;
        uint64 currentAllowance = _allowances[from][spender];
        require(currentAllowance >= amount, "insufficient allowance");
        unchecked {
            _approve(from, spender, currentAllowance - amount);
        }
        _transfer(from, to, amount);
        return true;
    }

    function pauseMinting() external onlyRole(ADMIN_ROLE) {
        mintingPaused = true;
    }

    function unpauseMinting() external onlyRole(ADMIN_ROLE) {
        mintingPaused = false;
    }

    function pauseBurning() external onlyRole(ADMIN_ROLE) {
        burningPaused = true;
    }

    function unpauseBurning() external onlyRole(ADMIN_ROLE) {
        burningPaused = false;
    }

    function _grantRole(bytes32 role, address account) internal {
        _roles[role][account] = true;
    }

    function _mint(address account, uint64 amount) internal {
        require(account != address(0), "zero address");
        _totalSupply += amount;
        _balances[account] += amount;
        emit Transfer(address(0), account, amount);
    }

    function _burn(address account, uint64 amount) internal {
        require(account != address(0), "zero address");
        require(_balances[account] >= amount, "insufficient balance");
        unchecked {
            _balances[account] -= amount;
        }
        _totalSupply -= amount;
        emit Transfer(account, address(0), amount);
    }

    function _transfer(address from, address to, uint64 amount) internal {
        require(from != address(0), "zero address");
        require(to != address(0), "zero address");
        require(_balances[from] >= amount, "insufficient balance");
        unchecked {
            _balances[from] -= amount;
        }
        _balances[to] += amount;
        emit Transfer(from, to, amount);
    }

    function _approve(address owner, address spender, uint64 amount) internal {
        require(owner != address(0), "zero address");
        require(spender != address(0), "zero address");
        _allowances[owner][spender] = amount;
        emit Approval(owner, spender, amount);
    }
}