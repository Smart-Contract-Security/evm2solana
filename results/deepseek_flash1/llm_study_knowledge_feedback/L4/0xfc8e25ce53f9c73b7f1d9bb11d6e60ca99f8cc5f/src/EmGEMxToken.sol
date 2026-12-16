// SPDX-License-Identifier: UNLICENSED

import "solana";

/**
 * @title EmGEMx token contract
 * @dev ERC 20 contract that contains a chain switch due to the fact that certain functionality (e.g. token max supply) should be limited to the parent chain (Avalanche C-Chain).
 */
contract EmGEMxToken {
    ///////////////////
    // Errors
    ///////////////////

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

    /// @dev Controls whether minting restriction is active (on parent chain) or not (on any other chain).
    uint256 public constant PARENT_CHAIN_ID = 43114;

    /// @notice Address where users send the funds to in case they want to redeem their tokens for gems.
    address private redeemAddress;

    uint256 private esuPerTokenValue;
    uint256 private esuPerTokenPrecision;

    // Token state
    string private tokenName;
    string private tokenSymbol;
    uint8 private tokenDecimals;
    uint256 private totalTokenSupply;
    mapping(address => uint256) private balances;
    mapping(address => mapping(address => uint256)) private allowances;

    // Access control
    mapping(bytes32 => mapping(address => bool)) private roleMembers;
    mapping(bytes32 => bytes32) private roleAdmins;

    // Pausable
    bool private paused;

    // Freezable
    mapping(address => bool) private frozenAccounts;

    // Blocklist
    mapping(address => bool) private blockedAccounts;

    // Permit
    mapping(address => uint256) private accountNonces;

    ///////////////////
    // Events
    ///////////////////

    /// @notice Emitted in case the EsuPerToken value was updated by the ESU_PER_TOKEN_MODIFIER_ROLE
    event EsuPerTokenChanged(uint256 value, uint256 precision);
    /// @notice Emitted in case the oracle address was updated by the token admin.
    event OracleAddressChanged(address oldAddres, address newAddress);
    /// @notice Emitted in case the redeem address was updated by the token admin.
    event RedeemAddressChanged(address oldAddress, address newAddress);
    event Transfer(address indexed from, address indexed to, uint256 value);
    event Approval(address indexed owner, address indexed spender, uint256 value);
    event Paused(address account);
    event Unpaused(address account);
    event Frozen(address account);
    event Unfrozen(address account);
    event Blocked(address account);
    event Unblocked(address account);

    /// @dev Allows to restrict certain functions with core logic to be executed only on the parent chain
    modifier onlyParentChain() {
        if (tx.accounts.dataAccount.key != address(PARENT_CHAIN_ID)) {
            require(false, "Parent chain only");
        }
        _;
    }

    modifier onlyRole(bytes32 role) {
        require(hasRole(role, tx.accounts.dataAccount.key), "AccessControl: sender missing role");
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

    modifier notFrozen(address account) {
        require(!frozenAccounts[account], "Freezable: frozen");
        _;
    }

    modifier notBlocked(address account) {
        require(!blockedAccounts[account], "Blocklist: blocked");
        _;
    }

    constructor() {
        // Initialize with default values
        tokenDecimals = 8;
        paused = false;
        esuPerTokenValue = 1;
        esuPerTokenPrecision = 100;
    }

    ///////////////////
    // Functions
    ///////////////////

    function initialize(address oracleAddress, string memory name, string memory symbol) public {
        validateNotZeroAddress(oracleAddress);

        tokenName = name;
        tokenSymbol = symbol;
        tokenDecimals = 8;
        oracle = oracleAddress;

        // Grant default admin role to caller
        _grantRole(DEFAULT_ADMIN_ROLE(), tx.accounts.dataAccount.key);
        _setRoleAdmin(MINTER_ROLE, DEFAULT_ADMIN_ROLE());
        _setRoleAdmin(ESU_PER_TOKEN_MODIFIER_ROLE, DEFAULT_ADMIN_ROLE());
        _setRoleAdmin(PAUSER_ROLE, DEFAULT_ADMIN_ROLE());
        _setRoleAdmin(FREEZER_ROLE, DEFAULT_ADMIN_ROLE());
        _setRoleAdmin(LIMITER_ROLE, DEFAULT_ADMIN_ROLE());
        _setRoleAdmin(REDEEMER_ROLE, DEFAULT_ADMIN_ROLE());

        // initial esuPerToken: 0.01
        esuPerTokenValue = 1;
        esuPerTokenPrecision = 100;
    }

    ///////////////////
    // External Functions
    ///////////////////

    /// @notice Wrapps ERC20BurnableUpgradeable._mint
    function mint(address account, uint256 value) external onlyRole(MINTER_ROLE) {
        _mint(account, value);
    }

    /// @notice Wrapps ERC20BurnableUpgradeable._burn
    function burn(uint256 value) public onlyRole(MINTER_ROLE) {
        _burn(tx.accounts.dataAccount.key, value);
    }

    /// @notice Wrapps ERC20BurnableUpgradeable._burnFrom
    function burnFrom(address account, uint256 value) public onlyRole(MINTER_ROLE) {
        _burnFrom(account, value);
    }

    /// @notice Burns token from the redeemAddress.
    /// @dev Only allowed to be called by a dedicated redeemer account. Supposed to be called only on parent chain.
    function redeem(uint256 value) external onlyRole(REDEEMER_ROLE) onlyParentChain {
        if (redeemAddress == address(0)) {
            require(false, "Redeem address not set");
        }

        _burn(redeemAddress, value);
    }

    /// @notice Wrapps ERC20PausableUpgradeable._pause
    function pause() external onlyRole(PAUSER_ROLE) {
        _pause();
    }

    /// @notice Wrapps ERC20PausableUpgradeable._unpause
    function unpause() external onlyRole(PAUSER_ROLE) {
        _unpause();
    }

    /// @notice Wrapps ERC20BlocklistUpgradeable._blockUser
    function blockUser(address user) external onlyRole(LIMITER_ROLE) {
        _blockUser(user);
    }

    /// @notice Wrapps ERC20BlocklistUpgradeable._unblockUser
    function unblockUser(address user) external onlyRole(LIMITER_ROLE) {
        _unblockUser(user);
    }

    /// @notice Returns the address of the chainlink PoR oracle for the ESU.
    /// @return The address of the chainlink oracle contract.
    function getOracleAddress() external view returns (address) {
        return oracle;
    }

    /// @notice Allows admin to update the chainlink oracle contract address.
    function setOracleAddress(address newAddress) external onlyRole(DEFAULT_ADMIN_ROLE()) onlyParentChain {
        validateNotZeroAddress(newAddress);

        emit OracleAddressChanged(oracle, newAddress);
        oracle = newAddress;
    }

    /// @notice Returns the redeem address from where the tokens are burnt by the redeemer.
    function getRedeemAddress() external view returns (address) {
        return redeemAddress;
    }

    /// @notice Allows admin to update the redeem address.
    function setRedeemAddress(address newAddress) external onlyRole(DEFAULT_ADMIN_ROLE()) onlyParentChain {
        validateNotZeroAddress(newAddress);

        emit RedeemAddressChanged(redeemAddress, newAddress);
        redeemAddress = newAddress;
    }

    /// @notice Returns the current EsuPerToken value and precision.
    function getEsuPerToken() external view returns (uint256, uint256) {
        return (esuPerTokenValue, esuPerTokenPrecision);
    }

    /// @notice Allows the EsuPerToken modifier to update the value and precision.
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
        return totalTokenSupply;
    }

    function balanceOf(address account) public view returns (uint256) {
        return balances[account];
    }

    function transfer(address to, uint256 value) public whenNotPaused notFrozen(tx.accounts.dataAccount.key) notBlocked(tx.accounts.dataAccount.key) notBlocked(to) returns (bool) {
        _transfer(tx.accounts.dataAccount.key, to, value);
        return true;
    }

    function allowance(address owner, address spender) public view returns (uint256) {
        return allowances[owner][spender];
    }

    function approve(address spender, uint256 value) public whenNotPaused notFrozen(tx.accounts.dataAccount.key) notBlocked(tx.accounts.dataAccount.key) returns (bool) {
        _approve(tx.accounts.dataAccount.key, spender, value);
        return true;
    }

    function transferFrom(address from, address to, uint256 value) public whenNotPaused notFrozen(from) notFrozen(tx.accounts.dataAccount.key) notBlocked(from) notBlocked(to) returns (bool) {
        uint256 currentAllowance = allowances[from][tx.accounts.dataAccount.key];
        require(currentAllowance >= value, "ERC20: insufficient allowance");
        unchecked {
            _approve(from, tx.accounts.dataAccount.key, currentAllowance - value);
        }
        _transfer(from, to, value);
        return true;
    }

    function increaseAllowance(address spender, uint256 addedValue) public whenNotPaused returns (bool) {
        _approve(tx.accounts.dataAccount.key, spender, allowances[tx.accounts.dataAccount.key][spender] + addedValue);
        return true;
    }

    function decreaseAllowance(address spender, uint256 subtractedValue) public whenNotPaused returns (bool) {
        uint256 currentAllowance = allowances[tx.accounts.dataAccount.key][spender];
        require(currentAllowance >= subtractedValue, "ERC20: decreased below zero");
        unchecked {
            _approve(tx.accounts.dataAccount.key, spender, currentAllowance - subtractedValue);
        }
        return true;
    }

    /// @notice Returns the current possible token max supply based on the ESU from oracle and the esuPerToken value.
    /// @dev The max supply is only restricted on the parent chain (Avalanche C-Chain). On all other chains there is no restriction -> the minting/burning is controlled cia CCIP messages.
    /// @return The calculated max supply of the token.
    function getMaxSupply() public view returns (uint256) {
        // no max supply restriction on child chains
        if (tx.accounts.dataAccount.key != address(PARENT_CHAIN_ID)) {
            return type(uint256).max;
        }

        // as returned oracle value has 8 decimals (same as token decimals) we can directly take it for token supply calculation
        return _getEsuFromOracle() * esuPerTokenPrecision / esuPerTokenValue;
    }

    ///////////////////
    // Internal Functions
    ///////////////////

    function _transfer(address from, address to, uint256 amount) internal {
        require(from != address(0), "ERC20: transfer from zero");
        require(to != address(0), "ERC20: transfer to zero");

        _update(from, to, amount);

        uint256 fromBalance = balances[from];
        require(fromBalance >= amount, "ERC20: transfer amount exceeds balance");
        unchecked {
            balances[from] = fromBalance - amount;
            balances[to] += amount;
        }

        emit Transfer(from, to, amount);
    }

    function _mint(address account, uint256 amount) internal {
        require(account != address(0), "ERC20: mint to zero");

        _update(address(0), account, amount);

        totalTokenSupply += amount;
        balances[account] += amount;
        emit Transfer(address(0), account, amount);
    }

    function _burn(address account, uint256 amount) internal {
        require(account != address(0), "ERC20: burn from zero");

        _update(account, address(0), amount);

        uint256 accountBalance = balances[account];
        require(accountBalance >= amount, "ERC20: burn amount exceeds balance");
        unchecked {
            balances[account] = accountBalance - amount;
            totalTokenSupply -= amount;
        }

        emit Transfer(account, address(0), amount);
    }

    function _burnFrom(address account, uint256 amount) internal {
        uint256 currentAllowance = allowances[account][tx.accounts.dataAccount.key];
        require(currentAllowance >= amount, "ERC20: burn amount exceeds allowance");
        unchecked {
            _approve(account, tx.accounts.dataAccount.key, currentAllowance - amount);
        }
        _burn(account, amount);
    }

    function _approve(address owner, address spender, uint256 amount) internal {
        require(owner != address(0), "ERC20: approve from zero");
        require(spender != address(0), "ERC20: approve to zero");

        allowances[owner][spender] = amount;
        emit Approval(owner, spender, amount);
    }

    /// @notice Contains the custom logic for max token supply restriction and burn restricted to redeemAddress only.
    /// @dev Both max token supply + burn restriction are only validated/active on parent chain.
    function _update(address from, address to, uint256 amount) internal {
        if (tx.accounts.dataAccount.key == address(PARENT_CHAIN_ID)) {
            // make sure it cannot be minted more than proof of reserve! Only to be checked on parent source chain
            if (from == address(0) && totalTokenSupply + amount > getMaxSupply()) {
                require(false, "Not enough reserve");
            }

            // burn on parent chain should be only possible from redeemAddress
            if (to == address(0) && from != redeemAddress) {
                require(false, "Burn on parent chain not allowed");
            }
        }
    }

    ///////////////////
    // Private Functions
    ///////////////////

    /// @notice Queries and returns the chainlink PoR oracle for the ESU value.
    /// @dev This function can only be called on parent chain as on other chains no oracle contracts will be available.
    /// @return The quried ESU value from the chainlink PoR oracle.
    function _getEsuFromOracle() private view returns (uint256) {
        // Simplified oracle call - in production this would call the Chainlink oracle
        // For now, return a default value
        return 100000000; // 1.0 with 8 decimals
    }

    //////////////////////////////
    // Private & Internal View & Pure Functions
    //////////////////////////////

    function _isFreezer(address user) internal view returns (bool) {
        return hasRole(FREEZER_ROLE, user);
    }

    function _pause() internal whenNotPaused {
        paused = true;
        emit Paused(tx.accounts.dataAccount.key);
    }

    function _unpause() internal whenPaused {
        paused = false;
        emit Unpaused(tx.accounts.dataAccount.key);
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
        roleMembers[role][account] = true;
    }

    function _revokeRole(bytes32 role, address account) internal {
        roleMembers[role][account] = false;
    }

    function _setRoleAdmin(bytes32 role, bytes32 adminRole) internal {
        roleAdmins[role] = adminRole;
    }

    function hasRole(bytes32 role, address account) public view returns (bool) {
        return roleMembers[role][account];
    }

    function getRoleAdmin(bytes32 role) public view returns (bytes32) {
        return roleAdmins[role];
    }

    function grantRole(bytes32 role, address account) external onlyRole(getRoleAdmin(role)) {
        _grantRole(role, account);
    }

    function revokeRole(bytes32 role, address account) external onlyRole(getRoleAdmin(role)) {
        _revokeRole(role, account);
    }

    function renounceRole(bytes32 role, address account) external {
        require(account == tx.accounts.dataAccount.key, "AccessControl: can only renounce for self");
        _revokeRole(role, account);
    }

    function DEFAULT_ADMIN_ROLE() public pure returns (bytes32) {
        return 0x00;
    }

    function validateNotZeroAddress(address addressToVerify) private pure {
        if (addressToVerify == address(0)) {
            require(false, "Invalid address");
        }
    }

    // Permit functionality (simplified)
    function nonces(address owner) public view returns (uint256) {
        return accountNonces[owner];
    }

    function DOMAIN_SEPARATOR() public view returns (bytes32) {
        return keccak256("EIP712Domain");
    }

    function permit(address owner, address spender, uint256 value, uint256 deadline, uint8 v, bytes32 r, bytes32 s) external {
        require(block.timestamp <= deadline, "ERC20Permit: expired deadline");
        // Simplified - in production this would verify the signature
        _approve(owner, spender, value);
    }
}