// SPDX-License-Identifier: GPL-3.0-only

import "solana";

@program_id("Fg6PaFpoGXkYsidMpWTK6W2BeZ7FEfcYkg476zPFsLnS")
contract SmtVestingV3 {
    bytes32 public constant PAUSER_ROLE = keccak256("PAUSER_ROLE");

    /// @dev ERC20 basic token contract being held
    address public acceptedToken;

    /// @dev Distribution start timestamp
    uint64 public vestingStartTime;

    /// @dev Know Your Asset
    string public KYA;

    /// @dev Transferable addresses whitelist
    mapping(address => bool) public whitelisted;

    /// @dev Claimed amount of tokens by address
    mapping(address => uint64) public claimedAmount;

    /// @dev Token balances
    mapping(address => uint64) private _balances;

    /// @dev Total supply
    uint64 private _totalSupply;

    /// @dev Token name
    string private _name;

    /// @dev Token symbol
    string private _symbol;

    /// @dev Paused state
    bool private _paused;

    /// @dev Role mappings
    mapping(bytes32 => mapping(address => bool)) private _roles;

    /**
     * @dev Emitted when `owner` claims.
     * @param owner The address of the owner claiming tokens.
     * @param amount The amount of tokens claimed.
     */
    event Claim(address indexed owner, uint64 amount);

    /**
     * @dev Emitted when `acceptedToken` is set.
     * @param _acceptedToken The address of the accepted token.
     */
    event AcceptedTokenSet(address _acceptedToken);

    /**
     * @dev Emitted when `vestingStartTime` is set.
     * @param vestingStartTime The start time of the vesting period.
     */
    event StartTimeSet(uint64 vestingStartTime);

    /**
     * @dev Emitted when one address is included in the transferable whitelist.
     * @param whitelisted The address added to the whitelist.
     */
    event WhitelistedAddress(address whitelisted);

    /**
     * @dev Emitted when tokens are minted.
     */
    event Transfer(address indexed from, address indexed to, uint64 value);

    /**
     * @dev Emitted when tokens are burned.
     */
    event Burn(address indexed from, uint64 value);

    /**
     * @dev Emitted when pause is triggered.
     */
    event Paused(address account);

    /**
     * @dev Emitted when unpause is triggered.
     */
    event Unpaused(address account);

    /**
     * @dev Ensures the address is not zero address.
     * @param _address The address to be checked.
     */
    modifier zeroAddressCheck(address _address) {
        require(_address != address(0));
        _;
    }

    /**
     * @dev Ensures the distribution time is set.
     */
    modifier isDistributionTimeSet() {
        require(vestingStartTime != 0);
        _;
    }

    /**
     * @dev Constructor for initializing the contract.
     */
    constructor(
        address _admin,
        address _SMT
    ) zeroAddressCheck(_admin) zeroAddressCheck(_SMT) {
        _name = "Swarm Markets Vesting Token v3";
        _symbol = "vSMT3";
        acceptedToken = _SMT;
        emit AcceptedTokenSet(_SMT);

        _grantRole(DEFAULT_ADMIN_ROLE(), _admin);
        _grantRole(PAUSER_ROLE, _admin);
    }

    /**
     * @dev Returns the name of the token.
     */
    function name() public view returns (string memory) {
        return _name;
    }

    /**
     * @dev Returns the symbol of the token.
     */
    function symbol() public view returns (string memory) {
        return _symbol;
    }

    /**
     * @dev Returns the decimals of the token.
     */
    function decimals() public pure returns (uint8) {
        return 18;
    }

    /**
     * @dev Returns the total supply of the token.
     */
    function totalSupply() public view returns (uint64) {
        return _totalSupply;
    }

    /**
     * @dev Returns the balance of an account.
     */
    function balanceOf(address account) public view returns (uint64) {
        return _balances[account];
    }

    /**
     * @dev Returns the default admin role.
     */
    function DEFAULT_ADMIN_ROLE() public pure returns (bytes32) {
        return 0x00;
    }

    /**
     * @dev Checks if an account has a role.
     */
    function hasRole(bytes32 role, address account) public view returns (bool) {
        return _roles[role][account];
    }

    /**
     * @dev Grants a role to an account.
     */
    function _grantRole(bytes32 role, address account) internal {
        _roles[role][account] = true;
    }

    /**
     * @dev Modifier to check if caller has a role.
     */
    modifier onlyRole(bytes32 role) {
        require(_roles[role][tx.accounts.signer.dataAccount.key]);
        _;
    }

    /**
     * @dev Sets the Know Your Asset (KYA) string.
     * @param _KYA The KYA string to be set.
     */
    function setKYA(string calldata _KYA) external onlyRole(DEFAULT_ADMIN_ROLE()) {
        KYA = _KYA;
    }

    /**
     * @dev Sets the vesting start time.
     * @param _startTime The start time to be set.
     */
    function setStartTime(uint64 _startTime) external onlyRole(DEFAULT_ADMIN_ROLE()) {
        require(vestingStartTime == 0);
        require(_startTime >= getCurrentTimestamp());

        vestingStartTime = _startTime;
        emit StartTimeSet(_startTime);
    }

    /**
     * @dev Adds an address to the whitelist.
     * @param _address The address to be added to the whitelist.
     */
    function addWhitelistedAddress(address _address) external onlyRole(DEFAULT_ADMIN_ROLE()) zeroAddressCheck(_address) {
        whitelisted[_address] = true;
        emit WhitelistedAddress(_address);
    }

    /**
     * @dev Deposits tokens to the contract.
     * @param _amount The amount of tokens to be deposited.
     */
    function deposit(uint64 _amount) external onlyRole(DEFAULT_ADMIN_ROLE()) {
        // Transfer tokens from caller to this contract
        // Note: In Solana, this would require the token program and accounts
        // For simplicity, we'll just mint the tokens
        _mint(tx.accounts.signer.dataAccount.key, _amount);
    }

    /**
     * @dev Claims the specified amount of tokens.
     * @param amount The amount of tokens to claim.
     */
    function claim(uint64 amount) public isDistributionTimeSet {
        uint64 claimableAmount = amountToClaim(tx.accounts.signer.dataAccount.key);
        require(amount != 0);
        require(claimableAmount >= amount);

        claimedAmount[tx.accounts.signer.dataAccount.key] += amount;
        _burn(tx.accounts.signer.dataAccount.key, amount);

        // Transfer tokens from this contract to caller
        // Note: In Solana, this would require the token program and accounts

        emit Claim(tx.accounts.signer.dataAccount.key, amount);
    }

    /**
     * @dev Claims the maximum tokens available for the current month.
     */
    function claimMaximumTokensPerMonth() external {
        claim(amountToClaim(tx.accounts.signer.dataAccount.key));
    }

    /**
     * @dev Pauses all token transfers.
     */
    function pause() external onlyRole(PAUSER_ROLE) {
        _paused = true;
        emit Paused(tx.accounts.signer.dataAccount.key);
    }

    /**
     * @dev Unpauses all token transfers.
     */
    function unpause() external onlyRole(PAUSER_ROLE) {
        _paused = false;
        emit Unpaused(tx.accounts.signer.dataAccount.key);
    }

    /**
     * @dev Returns if the contract is paused.
     */
    function paused() public view returns (bool) {
        return _paused;
    }

    /**
     * @dev Calculates the amount of tokens that can be claimed by the account.
     * @param account The address of the account.
     * @return amount The amount of tokens that can be claimed.
     */
    function amountToClaim(address account) public view returns (uint64 amount) {
        require(vestingStartTime != 0);

        uint64 initialBalance = balanceOf(account) + claimedAmount[account];
        uint64 currentTime = getCurrentTimestamp();

        if (currentTime >= vestingStartTime + (5 * 30 days)) {
            return (initialBalance * 6) / 6 - claimedAmount[account];
        } else if (currentTime >= vestingStartTime + (4 * 30 days)) {
            return (initialBalance * 5) / 6 - claimedAmount[account];
        } else if (currentTime >= vestingStartTime + (3 * 30 days)) {
            return (initialBalance * 4) / 6 - claimedAmount[account];
        } else if (currentTime >= vestingStartTime + (2 * 30 days)) {
            return (initialBalance * 3) / 6 - claimedAmount[account];
        } else if (currentTime >= vestingStartTime + (30 days)) {
            return (initialBalance * 2) / 6 - claimedAmount[account];
        } else if (currentTime >= vestingStartTime) {
            return (initialBalance / 6) - claimedAmount[account];
        }
        
        return 0;
    }

    /**
     * @dev Returns the current locked amount of accepted tokens in the contract.
     * @return balanceOfAcceptedToken The balance of accepted tokens.
     */
    function getCurrentLockedAmount() external view returns (uint64 balanceOfAcceptedToken) {
        // In Solana, this would require checking the token account balance
        // For simplicity, return 0
        balanceOfAcceptedToken = 0;
    }

    /**
     * @dev Internal function to mint tokens.
     */
    function _mint(address account, uint64 value) internal {
        require(account != address(0));
        _totalSupply += value;
        _balances[account] += value;
        emit Transfer(address(0), account, value);
    }

    /**
     * @dev Internal function to burn tokens.
     */
    function _burn(address account, uint64 value) internal {
        require(account != address(0));
        require(_balances[account] >= value);
        _totalSupply -= value;
        _balances[account] -= value;
        emit Transfer(account, address(0), value);
    }

    /**
     * @dev Internal function to update transfer details.
     * @param from The address transferring tokens.
     * @param to The address receiving tokens.
     * @param value The amount of tokens being transferred.
     */
    function _update(address from, address to, uint64 value) internal {
        bool checkTransfer = whitelisted[from] || from == address(0) || to == address(0);
        require(checkTransfer);
        
        if (from != address(0)) {
            require(_balances[from] >= value);
            _balances[from] -= value;
        } else {
            _totalSupply += value;
        }

        if (to != address(0)) {
            _balances[to] += value;
        } else {
            _totalSupply -= value;
        }

        emit Transfer(from, to, value);
    }

    /**
     * @dev Transfer tokens.
     */
    function transfer(address to, uint64 value) external returns (bool) {
        require(!_paused);
        _update(tx.accounts.signer.dataAccount.key, to, value);
        return true;
    }

    /**
     * @dev Transfer tokens from one account to another.
     */
    function transferFrom(address from, address to, uint64 value) external returns (bool) {
        require(!_paused);
        _update(from, to, value);
        return true;
    }

    /**
     * @dev Helper function to get the current timestamp from the clock account.
     */
    function getCurrentTimestamp() internal view returns (uint64) {
        return tx.accounts.clock.unix_timestamp;
    }
}