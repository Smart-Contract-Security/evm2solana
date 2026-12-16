// SPDX-License-Identifier: UNLICENSED

pragma solidity 0.8.22;

contract EmGEMxToken {
    ///////////////////
    // Errors
    ///////////////////
    error EmGEMxToken__NotEnoughReserve();
    error EmGEMxToken__InvalidAddress(address sender);
    error EmGEMxToken__RedeemAddressNotSet();
    error EmGEMxToken__BurnOnParentChainNotAllowed();
    error EmGEMxToken__ParentChainOnly();

    ///////////////////
    // Types
    ///////////////////
    address private oracle;

    ///////////////////
    // State Variables
    ///////////////////
    bytes32 public constant MINTER_ROLE = keccak256("MINTER_ROLE");
    bytes32 public constant ESU_PER_TOKEN_MODIFIER_ROLE = keccak256("ESU_PER_TOKEN_MODIFIER_ROLE");
    bytes32 public constant PAUSER_ROLE = keccak256("PAUSER_ROLE");
    bytes32 public constant FREEZER_ROLE = keccak256("FREEZER_ROLE");
    bytes32 public constant LIMITER_ROLE = keccak256("LIMITER_ROLE");
    bytes32 public constant REDEEMER_ROLE = keccak256("REDEEMER_ROLE");
    bytes32 public constant DEFAULT_ADMIN_ROLE = 0x00;

    uint256 public constant PARENT_CHAIN_ID = 43114;

    address private redeemAddress;
    address private _owner;

    uint256 private esuPerTokenValue;
    uint256 private esuPerTokenPrecision;

    string private _name;
    string private _symbol;
    mapping(address => uint256) private _balances;
    mapping(address => mapping(address => uint256)) private _allowances;
    uint256 private _totalSupply;
    bool private _paused;
    mapping(address => bool) private _frozen;
    mapping(address => bool) private _blocked;
    mapping(bytes32 => mapping(address => bool)) private _roles;
    mapping(bytes32 => bytes32) private _roleAdmins;
    bool private _initialized;

    ///////////////////
    // Events
    ///////////////////
    event EsuPerTokenChanged(uint256 value, uint256 precision);
    event OracleAddressChanged(address oldAddres, address newAddress);
    event RedeemAddressChanged(address oldAddress, address newAddress);
    event Transfer(address indexed from, address indexed to, uint256 value);
    event Approval(address indexed owner, address indexed spender, uint256 value);
    event Paused(address account);
    event Unpaused(address account);
    event RoleGranted(bytes32 indexed role, address indexed account, address indexed sender);
    event RoleRevoked(bytes32 indexed role, address indexed account, address indexed sender);
    event RoleAdminChanged(bytes32 indexed role, bytes32 indexed previousAdminRole, bytes32 indexed newAdminRole);

    modifier onlyRole(bytes32 role) {
        require(_roles[role][msg.sender], "AccessControl: unauthorized");
        _;
    }

    modifier onlyParentChain() {
        if (block.chainid != PARENT_CHAIN_ID) {
            revert EmGEMxToken__ParentChainOnly();
        }
        _;
    }

    modifier whenNotPaused() {
        require(!_paused, "Pausable: paused");
        _;
    }

    modifier whenPaused() {
        require(_paused, "Pausable: not paused");
        _;
    }

    constructor() @payer(msg.sender) {
        _initialized = true;
    }

    ///////////////////
    // Functions
    ///////////////////

    function initialize(address oracleAddress, string memory tokenName, string memory tokenSymbol) public {
        require(!_initialized, "Already initialized");
        _initialized = true;
        validateNotZeroAddress(oracleAddress);

        _name = tokenName;
        _symbol = tokenSymbol;
        oracle = oracleAddress;

        _owner = msg.sender;
        _grantRole(DEFAULT_ADMIN_ROLE, msg.sender);
        _setRoleAdmin(MINTER_ROLE, DEFAULT_ADMIN_ROLE);
        _setRoleAdmin(ESU_PER_TOKEN_MODIFIER_ROLE, DEFAULT_ADMIN_ROLE);
        _setRoleAdmin(PAUSER_ROLE, DEFAULT_ADMIN_ROLE);
        _setRoleAdmin(FREEZER_ROLE, DEFAULT_ADMIN_ROLE);
        _setRoleAdmin(LIMITER_ROLE, DEFAULT_ADMIN_ROLE);
        _setRoleAdmin(REDEEMER_ROLE, DEFAULT_ADMIN_ROLE);

        esuPerTokenValue = 1;
        esuPerTokenPrecision = 100;
    }

    function name() public view returns (string memory) {
        return _name;
    }

    function symbol() public view returns (string memory) {
        return _symbol;
    }

    function decimals() public pure returns (uint8) {
        return 8;
    }

    function totalSupply() public view returns (uint256) {
        return _totalSupply;
    }

    function balanceOf(address account) public view returns (uint256) {
        return _balances[account];
    }

    function transfer(address to, uint256 amount) public whenNotPaused returns (bool) {
        _update(msg.sender, to, amount);
        return true;
    }

    function allowance(address tokenOwner, address spender) public view returns (uint256) {
        return _allowances[tokenOwner][spender];
    }

    function approve(address spender, uint256 amount) public whenNotPaused returns (bool) {
        _approve(msg.sender, spender, amount, true);
        return true;
    }

    function transferFrom(address from, address to, uint256 amount) public whenNotPaused returns (bool) {
        uint256 currentAllowance = _allowances[from][msg.sender];
        require(currentAllowance >= amount, "ERC20: insufficient allowance");
        unchecked {
            _approve(from, msg.sender, currentAllowance - amount, false);
        }
        _update(from, to, amount);
        return true;
    }

    function mint(address account, uint256 value) external onlyRole(MINTER_ROLE) {
        _mint(account, value);
    }

    function burn(uint256 value) public virtual onlyRole(MINTER_ROLE) {
        _burn(msg.sender, value);
    }

    function burnFrom(address account, uint256 value) public virtual onlyRole(MINTER_ROLE) {
        uint256 currentAllowance = _allowances[account][msg.sender];
        require(currentAllowance >= value, "ERC20: insufficient allowance");
        unchecked {
            _approve(account, msg.sender, currentAllowance - value, false);
        }
        _burn(account, value);
    }

    function redeem(uint256 value) external onlyRole(REDEEMER_ROLE) onlyParentChain {
        if (redeemAddress == address(0)) {
            revert EmGEMxToken__RedeemAddressNotSet();
        }
        _burn(redeemAddress, value);
    }

    function pause() external onlyRole(PAUSER_ROLE) {
        _paused = true;
        emit Paused(msg.sender);
    }

    function unpause() external onlyRole(PAUSER_ROLE) {
        _paused = false;
        emit Unpaused(msg.sender);
    }

    function blockUser(address user) external onlyRole(LIMITER_ROLE) {
        _blocked[user] = true;
    }

    function unblockUser(address user) external onlyRole(LIMITER_ROLE) {
        _blocked[user] = false;
    }

    function freeze(address account) external onlyRole(FREEZER_ROLE) {
        _frozen[account] = true;
    }

    function unfreeze(address account) external onlyRole(FREEZER_ROLE) {
        _frozen[account] = false;
    }

    function isFrozen(address account) public view returns (bool) {
        return _frozen[account];
    }

    function isBlocked(address account) public view returns (bool) {
        return _blocked[account];
    }

    function paused() public view returns (bool) {
        return _paused;
    }

    function getOracleAddress() external view returns (address) {
        return oracle;
    }

    function setOracleAddress(address newAddress) external onlyRole(DEFAULT_ADMIN_ROLE) onlyParentChain {
        validateNotZeroAddress(newAddress);
        emit OracleAddressChanged(oracle, newAddress);
        oracle = newAddress;
    }

    function getRedeemAddress() external view returns (address) {
        return redeemAddress;
    }

    function setRedeemAddress(address newAddress) external onlyRole(DEFAULT_ADMIN_ROLE) onlyParentChain {
        validateNotZeroAddress(newAddress);
        emit RedeemAddressChanged(redeemAddress, newAddress);
        redeemAddress = newAddress;
    }

    function getEsuPerToken() external view returns (uint256, uint256) {
        return (esuPerTokenValue, esuPerTokenPrecision);
    }

    function setEsuPerToken(uint256 value, uint256 precision)
        external
        onlyRole(ESU_PER_TOKEN_MODIFIER_ROLE)
        onlyParentChain
    {
        esuPerTokenValue = value;
        esuPerTokenPrecision = precision;
        emit EsuPerTokenChanged(value, precision);
    }

    function getMaxSupply() public view returns (uint256) {
        if (block.chainid != PARENT_CHAIN_ID) {
            return type(uint256).max;
        }
        return _getEsuFromOracle() * esuPerTokenPrecision / esuPerTokenValue;
    }

    function hasRole(bytes32 role, address account) public view returns (bool) {
        return _roles[role][account];
    }

    function getRoleAdmin(bytes32 role) public view returns (bytes32) {
        return _roleAdmins[role];
    }

    function grantRole(bytes32 role, address account) public onlyRole(getRoleAdmin(role)) {
        _grantRole(role, account);
    }

    function revokeRole(bytes32 role, address account) public onlyRole(getRoleAdmin(role)) {
        _revokeRole(role, account);
    }

    function renounceRole(bytes32 role, address account) public {
        require(account == msg.sender, "AccessControl: can only renounce for self");
        _revokeRole(role, account);
    }

    function owner() public view returns (address) {
        return _owner;
    }

    ///////////////////
    // Internal Functions
    ///////////////////

    function _update(address from, address to, uint256 amount) internal virtual {
        require(!_paused, "Pausable: paused");

        if (from != address(0)) {
            require(!_frozen[from], "Freezable: sender frozen");
            require(!_blocked[from], "Blocklist: sender blocked");
        }
        if (to != address(0)) {
            require(!_frozen[to], "Freezable: recipient frozen");
            require(!_blocked[to], "Blocklist: recipient blocked");
        }

        if (block.chainid == PARENT_CHAIN_ID) {
            if (from == address(0) && totalSupply() + amount > getMaxSupply()) {
                revert EmGEMxToken__NotEnoughReserve();
            }
            if (to == address(0) && from != redeemAddress) {
                revert EmGEMxToken__BurnOnParentChainNotAllowed();
            }
        }

        if (from == address(0)) {
            _totalSupply += amount;
        } else {
            require(_balances[from] >= amount, "ERC20: insufficient balance");
            unchecked {
                _balances[from] -= amount;
            }
        }

        if (to == address(0)) {
            unchecked {
                _totalSupply -= amount;
            }
        } else {
            unchecked {
                _balances[to] += amount;
            }
        }

        emit Transfer(from, to, amount);
    }

    function _mint(address account, uint256 amount) internal virtual {
        require(account != address(0), "ERC20: mint to zero address");
        _update(address(0), account, amount);
    }

    function _burn(address account, uint256 amount) internal virtual {
        require(account != address(0), "ERC20: burn from zero address");
        _update(account, address(0), amount);
    }

    function _approve(address tokenOwner, address spender, uint256 amount, bool emitEvent) internal virtual {
        require(tokenOwner != address(0), "ERC20: approve from zero address");
        require(spender != address(0), "ERC20: approve to zero address");
        require(!_blocked[tokenOwner], "Blocklist: owner blocked");
        require(!_blocked[spender], "Blocklist: spender blocked");

        _allowances[tokenOwner][spender] = amount;
        if (emitEvent) {
            emit Approval(tokenOwner, spender, amount);
        }
    }

    function _grantRole(bytes32 role, address account) internal {
        if (!_roles[role][account]) {
            _roles[role][account] = true;
            emit RoleGranted(role, account, msg.sender);
        }
    }

    function _revokeRole(bytes32 role, address account) internal {
        if (_roles[role][account]) {
            _roles[role][account] = false;
            emit RoleRevoked(role, account, msg.sender);
        }
    }

    function _setRoleAdmin(bytes32 role, bytes32 adminRole) internal {
        bytes32 previousAdminRole = getRoleAdmin(role);
        _roleAdmins[role] = adminRole;
        emit RoleAdminChanged(role, previousAdminRole, adminRole);
    }

    ///////////////////
    // Private Functions
    ///////////////////

    function _getEsuFromOracle() private view returns (uint256) {
        // Solana does not support cross-contract calls to Chainlink oracles in the same way as EVM.
        // Returning 0 as a placeholder. The oracle integration must be adapted for Solana.
        return 0;
    }

    function validateNotZeroAddress(address addressToVerify) private pure {
        if (addressToVerify == address(0)) {
            revert EmGEMxToken__InvalidAddress(addressToVerify);
        }
    }
}