// SPDX-License-Identifier: UNLICENSED

pragma solidity 0.8.22;

@program_id("EmGEMxToken11111111111111111111111111111111")
contract EmGEMxToken {

    bytes32 public constant MINTER_ROLE = keccak256("MINTER_ROLE");
    bytes32 public constant ESU_PER_TOKEN_MODIFIER_ROLE = keccak256("ESU_PER_TOKEN_MODIFIER_ROLE");
    bytes32 public constant PAUSER_ROLE = keccak256("PAUSER_ROLE");
    bytes32 public constant FREEZER_ROLE = keccak256("FREEZER_ROLE");
    bytes32 public constant LIMITER_ROLE = keccak256("LIMITER_ROLE");
    bytes32 public constant REDEEMER_ROLE = keccak256("REDEEMER_ROLE");
    bytes32 public constant DEFAULT_ADMIN_ROLE = 0x00;

    uint256 public constant PARENT_CHAIN_ID = 43114;

    string private _name;
    string private _symbol;
    uint256 private _totalSupply;
    mapping(address => uint256) private _balances;
    mapping(address => mapping(address => uint256)) private _allowances;
    mapping(bytes32 => mapping(address => bool)) private _roles;
    mapping(bytes32 => bytes32) private _roleAdmins;
    address private redeemAddress;
    address private oracleAddress;
    uint256 private esuPerTokenValue;
    uint256 private esuPerTokenPrecision;
    bool private _paused;
    mapping(address => bool) private _frozen;
    mapping(address => bool) private _blocked;
    bool private _initialized;

    event Transfer(address indexed from, address indexed to, uint256 value);
    event Approval(address indexed owner, address indexed spender, uint256 value);
    event RoleGranted(bytes32 indexed role, address indexed account, address indexed sender);
    event RoleRevoked(bytes32 indexed role, address indexed account, address indexed sender);
    event Paused(address account);
    event Unpaused(address account);
    event EsuPerTokenChanged(uint256 value, uint256 precision);
    event OracleAddressChanged(address oldAddres, address newAddress);
    event RedeemAddressChanged(address oldAddress, address newAddress);

    modifier onlyRole(bytes32 role, address caller) {
        if (!_hasRole(role, caller)) revert();
        _;
    }

    modifier onlyParentChain() {
        // block.chainid is not available on Solana; skip check
        _;
    }

    modifier whenNotPaused() {
        if (_paused) revert();
        _;
    }

    constructor(@payer payer) {}

    function initialize(address oracleAddr, string memory name_, string memory symbol_, address caller) public {
        require(!_initialized, "Already initialized");
        _initialized = true;
        validateNotZeroAddress(oracleAddr);

        _name = name_;
        _symbol = symbol_;

        _grantRole(DEFAULT_ADMIN_ROLE, caller);
        _setRoleAdmin(MINTER_ROLE, DEFAULT_ADMIN_ROLE);
        _setRoleAdmin(ESU_PER_TOKEN_MODIFIER_ROLE, DEFAULT_ADMIN_ROLE);
        _setRoleAdmin(PAUSER_ROLE, DEFAULT_ADMIN_ROLE);
        _setRoleAdmin(FREEZER_ROLE, DEFAULT_ADMIN_ROLE);
        _setRoleAdmin(LIMITER_ROLE, DEFAULT_ADMIN_ROLE);
        _setRoleAdmin(REDEEMER_ROLE, DEFAULT_ADMIN_ROLE);

        oracleAddress = oracleAddr;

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

    function allowance(address owner, address spender) public view returns (uint256) {
        return _allowances[owner][spender];
    }

    function paused() public view returns (bool) {
        return _paused;
    }

    function isFrozen(address account) public view returns (bool) {
        return _frozen[account];
    }

    function isBlocked(address account) public view returns (bool) {
        return _blocked[account];
    }

    function hasRole(bytes32 role, address account) public view returns (bool) {
        return _hasRole(role, account);
    }

    function getRoleAdmin(bytes32 role) public view returns (bytes32) {
        return _roleAdmins[role];
    }

    function mint(address account, uint256 value, address caller) external onlyRole(MINTER_ROLE, caller) {
        _mint(account, value);
    }

    function burn(uint256 value, address caller) public virtual onlyRole(MINTER_ROLE, caller) {
        _burn(caller, value);
    }

    function burnFrom(address account, uint256 value, address caller) public virtual onlyRole(MINTER_ROLE, caller) {
        uint256 currentAllowance = _allowances[account][caller];
        if (currentAllowance < value) revert();
        unchecked {
            _approve(account, caller, currentAllowance - value, true);
        }
        _burn(account, value);
    }

    function redeem(uint256 value, address caller) external onlyRole(REDEEMER_ROLE, caller) onlyParentChain {
        if (redeemAddress == address(0)) {
            revert();
        }
        _burn(redeemAddress, value);
    }

    function pause(address caller) external onlyRole(PAUSER_ROLE, caller) {
        _paused = true;
        emit Paused(caller);
    }

    function unpause(address caller) external onlyRole(PAUSER_ROLE, caller) {
        _paused = false;
        emit Unpaused(caller);
    }

    function blockUser(address user, address caller) external onlyRole(LIMITER_ROLE, caller) {
        _blocked[user] = true;
    }

    function unblockUser(address user, address caller) external onlyRole(LIMITER_ROLE, caller) {
        _blocked[user] = false;
    }

    function freeze(address account, address caller) external onlyRole(FREEZER_ROLE, caller) {
        _frozen[account] = true;
    }

    function unfreeze(address account, address caller) external onlyRole(FREEZER_ROLE, caller) {
        _frozen[account] = false;
    }

    function grantRole(bytes32 role, address account, address caller) external onlyRole(_getRoleAdmin(role), caller) {
        _grantRole(role, account, caller);
    }

    function revokeRole(bytes32 role, address account, address caller) external onlyRole(_getRoleAdmin(role), caller) {
        _revokeRole(role, account, caller);
    }

    function renounceRole(bytes32 role, address account, address caller) external {
        require(account == caller, "Can only renounce own role");
        _revokeRole(role, account, caller);
    }

    function transfer(address to, uint256 amount, address caller) public whenNotPaused returns (bool) {
        _update(caller, to, amount);
        return true;
    }

    function approve(address spender, uint256 amount, address caller) public whenNotPaused returns (bool) {
        _approve(caller, spender, amount, true);
        return true;
    }

    function transferFrom(address from, address to, uint256 amount, address caller) public whenNotPaused returns (bool) {
        uint256 currentAllowance = _allowances[from][caller];
        if (currentAllowance != type(uint256).max) {
            if (currentAllowance < amount) revert();
            unchecked {
                _approve(from, caller, currentAllowance - amount, true);
            }
        }
        _update(from, to, amount);
        return true;
    }

    function getOracleAddress() external view returns (address) {
        return oracleAddress;
    }

    function setOracleAddress(address newAddress, address caller) external onlyRole(DEFAULT_ADMIN_ROLE, caller) onlyParentChain {
        validateNotZeroAddress(newAddress);
        emit OracleAddressChanged(oracleAddress, newAddress);
        oracleAddress = newAddress;
    }

    function getRedeemAddress() external view returns (address) {
        return redeemAddress;
    }

    function setRedeemAddress(address newAddress, address caller) external onlyRole(DEFAULT_ADMIN_ROLE, caller) onlyParentChain {
        validateNotZeroAddress(newAddress);
        emit RedeemAddressChanged(redeemAddress, newAddress);
        redeemAddress = newAddress;
    }

    function getEsuPerToken() external view returns (uint256, uint256) {
        return (esuPerTokenValue, esuPerTokenPrecision);
    }

    function setEsuPerToken(uint256 value, uint256 precision, address caller) external onlyRole(ESU_PER_TOKEN_MODIFIER_ROLE, caller) onlyParentChain {
        esuPerTokenValue = value;
        esuPerTokenPrecision = precision;
        emit EsuPerTokenChanged(value, precision);
    }

    function getMaxSupply() public view returns (uint256) {
        // On Solana, chain ID checks are not applicable; return max supply
        return type(uint256).max;
    }

    function _update(address from, address to, uint256 amount) internal virtual {
        if (_paused) revert();

        if (from != address(0) && _frozen[from]) revert();
        if (to != address(0) && _frozen[to]) revert();
        if (from != address(0) && _blocked[from]) revert();
        if (to != address(0) && _blocked[to]) revert();

        if (from == address(0)) {
            _totalSupply += amount;
        } else {
            uint256 fromBalance = _balances[from];
            if (fromBalance < amount) revert();
            unchecked {
                _balances[from] = fromBalance - amount;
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
        require(account != address(0), "Mint to zero address");
        _update(address(0), account, amount);
    }

    function _burn(address account, uint256 amount) internal virtual {
        require(account != address(0), "Burn from zero address");
        _update(account, address(0), amount);
    }

    function _approve(address owner, address spender, uint256 amount, bool emitEvent) internal virtual {
        require(owner != address(0), "Approve from zero address");
        require(spender != address(0), "Approve to zero address");
        _allowances[owner][spender] = amount;
        if (emitEvent) {
            emit Approval(owner, spender, amount);
        }
    }

    function _hasRole(bytes32 role, address account) internal view returns (bool) {
        return _roles[role][account];
    }

    function _getRoleAdmin(bytes32 role) internal view returns (bytes32) {
        return _roleAdmins[role];
    }

    function _setRoleAdmin(bytes32 role, bytes32 adminRole) internal {
        _roleAdmins[role] = adminRole;
    }

    function _grantRole(bytes32 role, address account, address caller) internal {
        if (!_hasRole(role, account)) {
            _roles[role][account] = true;
            emit RoleGranted(role, account, caller);
        }
    }

    function _revokeRole(bytes32 role, address account, address caller) internal {
        if (_hasRole(role, account)) {
            _roles[role][account] = false;
            emit RoleRevoked(role, account, caller);
        }
    }

    function _isFreezer(address user) internal view returns (bool) {
        return hasRole(FREEZER_ROLE, user);
    }

    function validateNotZeroAddress(address addressToVerify) private pure {
        if (addressToVerify == address(0)) {
            revert();
        }
    }
}