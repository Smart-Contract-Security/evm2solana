//SPDX-License-Identifier: CC-BY-NC-ND-4.0
pragma solidity ^0.8.22;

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
    uint256 public redemptionValue;
    bytes32 public termRepoId;
    uint256 public mintExposureCap;

    address public purchaseToken;
    address public termRepoCollateralManager;
    address public termRepoServicer;
    address public emitter;

    mapping(address => uint256) private _balances;
    mapping(address => mapping(address => uint256)) private _allowances;
    uint256 private _totalSupply;
    string private _name;
    string private _symbol;

    mapping(bytes32 => mapping(address => bool)) private _roles;

    event Transfer(address indexed from, address indexed to, uint256 value);
    event Approval(address indexed owner, address indexed spender, uint256 value);
    event RoleGranted(bytes32 indexed role, address indexed account, address indexed sender);

    error TermRepoTokenMintingPaused();
    error TermRepoTokenBurningPaused();
    error AlreadyTermContractPaired();
    error MintExposureCapExceeded();
    error Unauthorized();
    error ZeroAddressInConfig();

    modifier onlyRole(bytes32 role) {
        if (!_roles[role][msg.sender]) revert Unauthorized();
        _;
    }

    modifier whileMintingNotPaused() {
        if (mintingPaused) revert TermRepoTokenMintingPaused();
        _;
    }

    modifier whileBurningNotPaused() {
        if (burningPaused) revert TermRepoTokenBurningPaused();
        _;
    }

    modifier notTermContractPaired() {
        if (termContractPaired) revert AlreadyTermContractPaired();
        termContractPaired = true;
        _;
    }

    constructor() {}

    function initialize(
        string calldata termRepoId_,
        string calldata name_,
        string calldata symbol_,
        uint8 decimalPlaces_,
        uint256 redemptionValue_,
        uint256 mintExposureCap_,
        address termInitializer_,
        address purchaseToken_,
        address termRepoCollateralManager_,
        address termRepoServicer_
    ) external {
        _name = name_;
        _symbol = symbol_;
        _grantRole(INITIALIZER_ROLE, termInitializer_);

        decimalPlaces = decimalPlaces_;
        redemptionValue = redemptionValue_;
        if (purchaseToken_ == address(0) || termRepoCollateralManager_ == address(0) || termRepoServicer_ == address(0)) {
            revert ZeroAddressInConfig();
        }
        purchaseToken = purchaseToken_;
        termRepoCollateralManager = termRepoCollateralManager_;
        termRepoServicer = termRepoServicer_;

        termRepoId = keccak256(abi.encodePacked(termRepoId_));
        mintExposureCap = mintExposureCap_;
        mintingPaused = false;
        termContractPaired = false;
    }

    function pairTermContracts(
        address termRepoServicer_,
        address emitter_,
        address devopsMultisig_,
        address adminWallet_
    ) external onlyRole(INITIALIZER_ROLE) notTermContractPaired {
        emitter = emitter_;
        _grantRole(ADMIN_ROLE, adminWallet_);
        _grantRole(MINTER_ROLE, termRepoServicer_);
        _grantRole(BURNER_ROLE, termRepoServicer_);
        _grantRole(DEVOPS_ROLE, devopsMultisig_);
    }

    function resetMintExposureCap(uint256 mintExposureCap_) external onlyRole(ADMIN_ROLE) {
        mintExposureCap = mintExposureCap_;
    }

    function totalRedemptionValue() external view returns (uint256) {
        return (_totalSupply * redemptionValue) / 1e18;
    }

    function burn(address account, uint256 amount) external onlyRole(BURNER_ROLE) whileBurningNotPaused {
        _burn(account, amount);
        mintExposureCap += amount;
    }

    function burnAndReturnValue(address account, uint256 amount) external onlyRole(BURNER_ROLE) whileBurningNotPaused returns (uint256) {
        _burn(account, amount);
        mintExposureCap += amount;
        uint256 valueBurned = (amount * redemptionValue) / 1e18;
        return valueBurned;
    }

    function mintRedemptionValue(address account, uint256 redemptionAmount) external whileMintingNotPaused onlyRole(MINTER_ROLE) returns (uint256) {
        uint256 numTokens = (redemptionAmount * 1e18) / redemptionValue;
        _mint(account, numTokens);
        return numTokens;
    }

    function mintTokens(address account, uint256 numTokens) external whileMintingNotPaused onlyRole(MINTER_ROLE) returns (uint256) {
        _mint(account, numTokens);
        uint256 redemptionValueMinted = (numTokens * redemptionValue) / 1e18;
        return redemptionValueMinted;
    }

    function decrementMintExposureCap(uint256 supplyMinted) external onlyRole(MINTER_ROLE) {
        if (supplyMinted > mintExposureCap) revert MintExposureCapExceeded();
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

    function totalSupply() public view returns (uint256) {
        return _totalSupply;
    }

    function balanceOf(address account) public view returns (uint256) {
        return _balances[account];
    }

    function transfer(address to, uint256 amount) public returns (bool) {
        _transfer(msg.sender, to, amount);
        return true;
    }

    function allowance(address owner, address spender) public view returns (uint256) {
        return _allowances[owner][spender];
    }

    function approve(address spender, uint256 amount) public returns (bool) {
        _approve(msg.sender, spender, amount);
        return true;
    }

    function transferFrom(address from, address to, uint256 amount) public returns (bool) {
        uint256 currentAllowance = _allowances[from][msg.sender];
        require(currentAllowance >= amount, "ERC20: insufficient allowance");
        unchecked {
            _approve(from, msg.sender, currentAllowance - amount);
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

    function hasRole(bytes32 role, address account) public view returns (bool) {
        return _roles[role][account];
    }

    function _grantRole(bytes32 role, address account) internal {
        _roles[role][account] = true;
        emit RoleGranted(role, account, msg.sender);
    }

    function _transfer(address from, address to, uint256 amount) internal {
        require(from != address(0), "ERC20: transfer from zero");
        require(to != address(0), "ERC20: transfer to zero");
        uint256 fromBalance = _balances[from];
        require(fromBalance >= amount, "ERC20: insufficient balance");
        unchecked {
            _balances[from] = fromBalance - amount;
            _balances[to] += amount;
        }
        emit Transfer(from, to, amount);
    }

    function _mint(address account, uint256 amount) internal {
        require(account != address(0), "ERC20: mint to zero");
        _totalSupply += amount;
        unchecked {
            _balances[account] += amount;
        }
        emit Transfer(address(0), account, amount);
    }

    function _burn(address account, uint256 amount) internal {
        require(account != address(0), "ERC20: burn from zero");
        uint256 accountBalance = _balances[account];
        require(accountBalance >= amount, "ERC20: burn exceeds balance");
        unchecked {
            _balances[account] = accountBalance - amount;
            _totalSupply -= amount;
        }
        emit Transfer(account, address(0), amount);
    }

    function _approve(address owner, address spender, uint256 amount) internal {
        require(owner != address(0), "ERC20: approve from zero");
        require(spender != address(0), "ERC20: approve to zero");
        _allowances[owner][spender] = amount;
        emit Approval(owner, spender, amount);
    }
}