// SPDX-License-Identifier: UNLICENSED

import "solana";

@program_id("EmGEMxToken111111111111111111111111111111")
contract EmGEMxToken {
    ///////////////////
    // Constants
    ///////////////////
    bytes32 public constant MINTER_ROLE = keccak256("MINTER_ROLE");
    bytes32 public constant ESU_PER_TOKEN_MODIFIER_ROLE = keccak256("ESU_PER_TOKEN_MODIFIER_ROLE");
    bytes32 public constant PAUSER_ROLE = keccak256("PAUSER_ROLE");
    bytes32 public constant FREEZER_ROLE = keccak256("FREEZER_ROLE");
    bytes32 public constant LIMITER_ROLE = keccak256("LIMITER_ROLE");
    bytes32 public constant REDEEMER_ROLE = keccak256("REDEEMER_ROLE");
    bytes32 public constant DEFAULT_ADMIN_ROLE = 0x00;

    uint256 public constant PARENT_CHAIN_ID = 43114;

    ///////////////////
    // State Variables
    ///////////////////
    address private oracleAddress;
    address private redeemAddress;
    uint256 private esuPerTokenValue;
    uint256 private esuPerTokenPrecision;
    uint256 private totalSupplyValue;
    mapping(address => uint256) private balances;
    mapping(address => mapping(address => uint256)) private allowances;
    mapping(address => bool) private frozenAccounts;
    mapping(address => bool) private blockedAccounts;
    mapping(bytes32 => mapping(address => bool)) private roles;
    mapping(address => bool) private initialized;
    bool private paused;
    string private tokenName;
    string private tokenSymbol;
    uint8 private tokenDecimals = 8;
    address private contractOwner;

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
    event Frozen(address account);
    event Unfrozen(address account);
    event Blocked(address account);
    event Unblocked(address account);
    event RoleGranted(bytes32 indexed role, address indexed account, address indexed sender);
    event RoleRevoked(bytes32 indexed role, address indexed account, address indexed sender);
    event RoleAdminChanged(bytes32 indexed role, bytes32 indexed previousAdminRole, bytes32 indexed newAdminRole);

    ///////////////////
    // Modifiers
    ///////////////////
    modifier onlyRole(bytes32 role) {
        require(hasRole(role, tx.accounts.signer.dataAccount.key), "AccessControl: sender missing role");
        _;
    }

    modifier onlyParentChain() {
        require(tx.accounts.clock.dataAccount.slot == PARENT_CHAIN_ID, "Parent chain only");
        _;
    }

    modifier whenNotPaused() {
        require(!paused, "Pausable: paused");
        _;
    }

    modifier whenPaused() {
        require(paused, "Pausable: not paused");
        _;
    }

    ///////////////////
    // Constructor
    ///////////////////
    constructor() {
        _disableInitializers();
    }

    ///////////////////
    // Initializer
    ///////////////////
    function initialize(address oracleAddress_, string memory name, string memory symbol) public {
        require(!initialized[tx.accounts.signer.dataAccount.key], "Initializable: contract is already initialized");
        initialized[tx.accounts.signer.dataAccount.key] = true;

        validateNotZeroAddress(oracleAddress_);

        tokenName = name;
        tokenSymbol = symbol;
        tokenDecimals = 8;
        contractOwner = tx.accounts.signer.dataAccount.key;

        _grantRole(DEFAULT_ADMIN_ROLE, tx.accounts.signer.dataAccount.key);
        _setRoleAdmin(MINTER_ROLE, DEFAULT_ADMIN_ROLE);
        _setRoleAdmin(ESU_PER_TOKEN_MODIFIER_ROLE, DEFAULT_ADMIN_ROLE);
        _setRoleAdmin(PAUSER_ROLE, DEFAULT_ADMIN_ROLE);
        _setRoleAdmin(FREEZER_ROLE, DEFAULT_ADMIN_ROLE);
        _setRoleAdmin(LIMITER_ROLE, DEFAULT_ADMIN_ROLE);
        _setRoleAdmin(REDEEMER_ROLE, DEFAULT_ADMIN_ROLE);

        oracleAddress = oracleAddress_;

        // initial esuPerToken: 0.01
        esuPerTokenValue = 1;
        esuPerTokenPrecision = 100;
    }

    ///////////////////
    // External Functions
    ///////////////////

    function mint(address account, uint256 value) external onlyRole(MINTER_ROLE) {
        _mint(account, value);
    }

    function burn(uint256 value) public onlyRole(MINTER_ROLE) {
        _burn(tx.accounts.signer.dataAccount.key, value);
    }

    function burnFrom(address account, uint256 value) public onlyRole(MINTER_ROLE) {
        uint256 currentAllowance = allowances[account][tx.accounts.signer.dataAccount.key];
        require(currentAllowance >= value, "ERC20: burn amount exceeds allowance");
        unchecked {
            allowances[account][tx.accounts.signer.dataAccount.key] = currentAllowance - value;
        }
        _burn(account, value);
    }

    function redeem(uint256 value) external onlyRole(REDEEMER_ROLE) onlyParentChain {
        require(redeemAddress != address(0), "Redeem address not set");
        _burn(redeemAddress, value);
    }

    function pause() external onlyRole(PAUSER_ROLE) {
        _pause();
    }

    function unpause() external onlyRole(PAUSER_ROLE) {
        _unpause();
    }

    function blockUser(address user) external onlyRole(LIMITER_ROLE) {
        _blockUser(user);
    }

    function unblockUser(address user) external onlyRole(LIMITER_ROLE) {
        _unblockUser(user);
    }

    function getOracleAddress() external view returns (address) {
        return oracleAddress;
    }

    function setOracleAddress(address newAddress) external onlyRole(DEFAULT_ADMIN_ROLE) onlyParentChain {
        validateNotZeroAddress(newAddress);
        emit OracleAddressChanged(oracleAddress, newAddress);
        oracleAddress = newAddress;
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

    function decimals() public pure returns (uint8) {
        return 8;
    }

    function name() public view returns (string memory) {
        return tokenName;
    }

    function symbol() public view returns (string memory) {
        return tokenSymbol;
    }

    function totalSupply() public view returns (uint256) {
        return totalSupplyValue;
    }

    function balanceOf(address account) public view returns (uint256) {
        return balances[account];
    }

    function transfer(address to, uint256 value) public returns (bool) {
        _transfer(tx.accounts.signer.dataAccount.key, to, value);
        return true;
    }

    function allowance(address owner, address spender) public view returns (uint256) {
        return allowances[owner][spender];
    }

    function approve(address spender, uint256 value) public returns (bool) {
        _approve(tx.accounts.signer.dataAccount.key, spender, value);
        return true;
    }

    function transferFrom(address from, address to, uint256 value) public returns (bool) {
        uint256 currentAllowance = allowances[from][tx.accounts.signer.dataAccount.key];
        require(currentAllowance >= value, "ERC20: transfer amount exceeds allowance");
        unchecked {
            allowances[from][tx.accounts.signer.dataAccount.key] = currentAllowance - value;
        }
        _transfer(from, to, value);
        return true;
    }

    function getMaxSupply() public view returns (uint256) {
        if (tx.accounts.clock.dataAccount.slot != PARENT_CHAIN_ID) {
            return type(uint256).max;
        }
        return _getEsuFromOracle() * esuPerTokenPrecision / esuPerTokenValue;
    }

    function isFrozen(address account) public view returns (bool) {
        return frozenAccounts[account];
    }

    function isBlocked(address account) public view returns (bool) {
        return blockedAccounts[account];
    }

    function hasRole(bytes32 role, address account) public view returns (bool) {
        return roles[role][account];
    }

    function grantRole(bytes32 role, address account) external onlyRole(DEFAULT_ADMIN_ROLE) {
        _grantRole(role, account);
    }

    function revokeRole(bytes32 role, address account) external onlyRole(DEFAULT_ADMIN_ROLE) {
        _revokeRole(role, account);
    }

    function renounceRole(bytes32 role, address account) external {
        require(account == tx.accounts.signer.dataAccount.key, "AccessControl: can only renounce roles for self");
        _revokeRole(role, account);
    }

    function getRoleAdmin(bytes32 role) public view returns (bytes32) {
        return DEFAULT_ADMIN_ROLE;
    }

    function getOwner() public view returns (address) {
        return contractOwner;
    }

    function transferOwnership(address newOwner) external onlyRole(DEFAULT_ADMIN_ROLE) {
        require(newOwner != address(0), "Ownable: new owner is the zero address");
        contractOwner = newOwner;
    }

    ///////////////////
    // Internal Functions
    ///////////////////

    function _transfer(address from, address to, uint256 amount) internal {
        require(from != address(0), "ERC20: transfer from the zero address");
        require(to != address(0), "ERC20: transfer to the zero address");
        require(!blockedAccounts[from], "Blocklist: sender blocked");
        require(!blockedAccounts[to], "Blocklist: recipient blocked");
        require(!frozenAccounts[from], "Freezable: sender frozen");
        require(!frozenAccounts[to], "Freezable: recipient frozen");
        require(!paused, "Pausable: paused");

        uint256 fromBalance = balances[from];
        require(fromBalance >= amount, "ERC20: transfer amount exceeds balance");
        unchecked {
            balances[from] = fromBalance - amount;
            balances[to] += amount;
        }

        emit Transfer(from, to, amount);
    }

    function _mint(address account, uint256 amount) internal {
        require(account != address(0), "ERC20: mint to the zero address");
        require(!blockedAccounts[account], "Blocklist: account blocked");
        require(!paused, "Pausable: paused");

        if (tx.accounts.clock.dataAccount.slot == PARENT_CHAIN_ID) {
            require(totalSupplyValue + amount <= getMaxSupply(), "Not enough reserve");
        }

        totalSupplyValue += amount;
        balances[account] += amount;
        emit Transfer(address(0), account, amount);
    }

    function _burn(address account, uint256 amount) internal {
        require(account != address(0), "ERC20: burn from the zero address");
        require(!paused, "Pausable: paused");

        if (tx.accounts.clock.dataAccount.slot == PARENT_CHAIN_ID) {
            require(account == redeemAddress, "Burn on parent chain not allowed");
        }

        uint256 accountBalance = balances[account];
        require(accountBalance >= amount, "ERC20: burn amount exceeds balance");
        unchecked {
            balances[account] = accountBalance - amount;
            totalSupplyValue -= amount;
        }

        emit Transfer(account, address(0), amount);
    }

    function _approve(address owner, address spender, uint256 value) internal {
        require(owner != address(0), "ERC20: approve from the zero address");
        require(spender != address(0), "ERC20: approve to the zero address");
        require(!blockedAccounts[owner], "Blocklist: owner blocked");
        require(!blockedAccounts[spender], "Blocklist: spender blocked");

        allowances[owner][spender] = value;
        emit Approval(owner, spender, value);
    }

    function _pause() internal whenNotPaused {
        paused = true;
        emit Paused(tx.accounts.signer.dataAccount.key);
    }

    function _unpause() internal whenPaused {
        paused = false;
        emit Unpaused(tx.accounts.signer.dataAccount.key);
    }

    function _blockUser(address user) internal {
        require(user != address(0), "Blocklist: zero address");
        require(!blockedAccounts[user], "Blocklist: already blocked");
        blockedAccounts[user] = true;
        emit Blocked(user);
    }

    function _unblockUser(address user) internal {
        require(user != address(0), "Blocklist: zero address");
        require(blockedAccounts[user], "Blocklist: not blocked");
        blockedAccounts[user] = false;
        emit Unblocked(user);
    }

    function _freeze(address user) internal {
        require(user != address(0), "Freezable: zero address");
        require(!frozenAccounts[user], "Freezable: already frozen");
        frozenAccounts[user] = true;
        emit Frozen(user);
    }

    function _unfreeze(address user) internal {
        require(user != address(0), "Freezable: zero address");
        require(frozenAccounts[user], "Freezable: not frozen");
        frozenAccounts[user] = false;
        emit Unfrozen(user);
    }

    function _grantRole(bytes32 role, address account) internal {
        if (!roles[role][account]) {
            roles[role][account] = true;
            emit RoleGranted(role, account, tx.accounts.signer.dataAccount.key);
        }
    }

    function _revokeRole(bytes32 role, address account) internal {
        if (roles[role][account]) {
            roles[role][account] = false;
            emit RoleRevoked(role, account, tx.accounts.signer.dataAccount.key);
        }
    }

    function _setRoleAdmin(bytes32 role, bytes32 adminRole) internal {
        emit RoleAdminChanged(role, DEFAULT_ADMIN_ROLE, adminRole);
    }

    function _disableInitializers() internal {
        initialized[tx.accounts.signer.dataAccount.key] = true;
    }

    function _isFreezer(address user) internal view returns (bool) {
        return hasRole(FREEZER_ROLE, user);
    }

    ///////////////////
    // Private Functions
    ///////////////////

    function _getEsuFromOracle() private view returns (uint256) {
        // In Solana, we can't call external contracts directly in the same way.
        // This would need to be handled via CPI or oracle data passed in accounts.
        // For this port, we'll return a placeholder value.
        // In a real implementation, you would need to pass oracle data as account data.
        return 100000000; // Placeholder: 1.0 with 8 decimals
    }

    function validateNotZeroAddress(address addressToVerify) private pure {
        require(addressToVerify != address(0), "Invalid address");
    }
}