// SPDX-License-Identifier: GPL-3.0-only
pragma solidity ^0.8.24;

import "@openzeppelin/contracts-v5/token/ERC20/IERC20.sol";

error ZeroAddressError();
error StartTimeError();
error StartTimeSetError();
error StartTimeNotSetError();
error OnlyWhitelistedTransfersError();
error AmountToClaimTooBigError(uint256 amountToClaim);
error NothingToClaimError();
error AccounMustBePAUSER(address _account);

/**
 * @title SmtVesting
 * @dev Contract module used to lock SMT during Vesting period.
 * @author Swarm
 */
contract SmtVestingV3 {
    bytes32 public constant PAUSER_ROLE = keccak256("PAUSER_ROLE");
    bytes32 public constant DEFAULT_ADMIN_ROLE = 0x00;

    /// @dev ERC20 basic token contract being held
    address public acceptedToken;

    /// @dev Distribution start timestamp
    uint256 public vestingStartTime;

    /// @dev Know Your Asset
    string public KYA;

    /// @dev Transferable addresses whitelist
    mapping(address => bool) public whitelisted;

    /// @dev Claimed amount of tokens by address
    mapping(address => uint256) public claimedAmount;

    /// @dev Token balances
    mapping(address => uint256) private _balances;

    /// @dev Total token supply
    uint256 private _totalSupply;

    /// @dev Token name
    string private _name;

    /// @dev Token symbol
    string private _symbol;

    /// @dev Paused state
    bool private _paused;

    /// @dev Role-based access control
    mapping(bytes32 => mapping(address => bool)) private _roles;

    /**
     * @dev Emitted when `owner` claims.
     * @param owner The address of the owner claiming tokens.
     * @param amount The amount of tokens claimed.
     */
    event Claim(address indexed owner, uint256 amount);

    /**
     * @dev Emitted when `acceptedToken` is set.
     * @param _acceptedToken The address of the accepted token.
     */
    event AcceptedTokenSet(address _acceptedToken);

    /**
     * @dev Emitted when `vestingStartTime` is set.
     * @param vestingStartTime The start time of the vesting period.
     */
    event StartTimeSet(uint256 vestingStartTime);

    /**
     * @dev Emitted when one address is included in the transferable whitelist.
     * @param whitelisted The address added to the whitelist.
     */
    event WhitelistedAddress(address whitelisted);

    /**
     * @dev Emitted when tokens are transferred.
     */
    event Transfer(address indexed from, address indexed to, uint256 value);

    /**
     * @dev Emitted when tokens are minted.
     */
    event Mint(address indexed to, uint256 value);

    /**
     * @dev Emitted when tokens are burned.
     */
    event Burn(address indexed from, uint256 value);

    /**
     * @dev Emitted when the contract is paused.
     */
    event Paused(address account);

    /**
     * @dev Emitted when the contract is unpaused.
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
     * @dev Modifier to check if caller has a specific role.
     */
    modifier onlyRole(bytes32 role) {
        require(_roles[role][msg.sender]);
        _;
    }

    /**
     * @dev Modifier to check if contract is not paused.
     */
    modifier whenNotPaused() {
        require(!_paused);
        _;
    }

    /**
     * @dev Modifier to check if contract is paused.
     */
    modifier whenPaused() {
        require(_paused);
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

        _grantRole(DEFAULT_ADMIN_ROLE, _admin);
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
     * @dev Returns the number of decimals used by the token.
     */
    function decimals() public pure returns (uint8) {
        return 18;
    }

    /**
     * @dev Returns the total supply of the token.
     */
    function totalSupply() public view returns (uint256) {
        return _totalSupply;
    }

    /**
     * @dev Returns the balance of the specified account.
     */
    function balanceOf(address account) public view returns (uint256) {
        return _balances[account];
    }

    /**
     * @dev Returns whether the contract is paused.
     */
    function paused() public view returns (bool) {
        return _paused;
    }

    /**
     * @dev Grants a role to an account.
     */
    function _grantRole(bytes32 role, address account) internal {
        _roles[role][account] = true;
    }

    /**
     * @dev Sets the Know Your Asset (KYA) string.
     * @param _KYA The KYA string to be set.
     */
    function setKYA(string calldata _KYA) external onlyRole(DEFAULT_ADMIN_ROLE) {
        KYA = _KYA;
    }

    /**
     * @dev Sets the vesting start time.
     * @param _startTime The start time to be set.
     */
    function setStartTime(uint256 _startTime) external onlyRole(DEFAULT_ADMIN_ROLE) {
        require(vestingStartTime == 0);
        require(_startTime >= block.timestamp);

        vestingStartTime = _startTime;
        emit StartTimeSet(_startTime);
    }

    /**
     * @dev Adds an address to the whitelist.
     * @param _address The address to be added to the whitelist.
     */
    function addWhitelistedAddress(address _address) external onlyRole(DEFAULT_ADMIN_ROLE) zeroAddressCheck(_address) {
        whitelisted[_address] = true;
        emit WhitelistedAddress(_address);
    }

    /**
     * @dev Deposits tokens to the contract.
     * @param _amount The amount of tokens to be deposited.
     */
    function deposit(uint256 _amount) external onlyRole(DEFAULT_ADMIN_ROLE) {
        IERC20(acceptedToken).transferFrom(msg.sender, address(this), _amount);
        _mint(msg.sender, _amount);
    }

    /**
     * @dev Claims the specified amount of tokens.
     * @param amount The amount of tokens to claim.
     */
    function claim(uint256 amount) public isDistributionTimeSet whenNotPaused {
        uint256 claimableAmount = amountToClaim(msg.sender);
        require(amount != 0);
        require(claimableAmount >= amount);

        claimedAmount[msg.sender] += amount;
        _burn(msg.sender, amount);

        IERC20(acceptedToken).transfer(msg.sender, amount);

        emit Claim(msg.sender, amount);
    }

    /**
     * @dev Claims the maximum tokens available for the current month.
     */
    function claimMaximumTokensPerMonth() external whenNotPaused {
        claim(amountToClaim(msg.sender));
    }

    /**
     * @dev Pauses all token transfers.
     *
     * Requirements:
     *
     * - the caller must have the `PAUSER_ROLE`.
     */
    function pause() external onlyRole(PAUSER_ROLE) whenNotPaused {
        _paused = true;
        emit Paused(msg.sender);
    }

    /**
     * @dev Unpauses all token transfers.
     *
     * Requirements:
     *
     * - the caller must have the `PAUSER_ROLE`.
     */
    function unpause() external onlyRole(PAUSER_ROLE) whenPaused {
        _paused = false;
        emit Unpaused(msg.sender);
    }

    /**
     * @dev Calculates the amount of tokens that can be claimed by the account.
     * @param account The address of the account.
     * @return amount The amount of tokens that can be claimed.
     */
    function amountToClaim(address account) public view returns (uint256 amount) {
        require(vestingStartTime != 0);

        uint256 initialBalance = balanceOf(account) + claimedAmount[account];

        if (block.timestamp >= vestingStartTime + (5 * 30 days)) {
            return (initialBalance * 6) / 6 - claimedAmount[account];
        } else if (block.timestamp >= vestingStartTime + (4 * 30 days)) {
            return (initialBalance * 5) / 6 - claimedAmount[account];
        } else if (block.timestamp >= vestingStartTime + (3 * 30 days)) {
            return (initialBalance * 4) / 6 - claimedAmount[account];
        } else if (block.timestamp >= vestingStartTime + (2 * 30 days)) {
            return (initialBalance * 3) / 6 - claimedAmount[account];
        } else if (block.timestamp >= vestingStartTime + (30 days)) {
            return (initialBalance * 2) / 6 - claimedAmount[account];
        } else if (block.timestamp >= vestingStartTime) {
            return (initialBalance / 6) - claimedAmount[account];
        }
        return 0;
    }

    /**
     * @dev Returns the current locked amount of accepted tokens in the contract.
     * @return balanceOfAcceptedToken The balance of accepted tokens.
     */
    function getCurrentLockedAmount() external view returns (uint256 balanceOfAcceptedToken) {
        balanceOfAcceptedToken = IERC20(acceptedToken).balanceOf(address(this));
    }

    /**
     * @dev Internal function to mint tokens.
     */
    function _mint(address account, uint256 amount) internal {
        require(account != address(0));
        _totalSupply += amount;
        _balances[account] += amount;
        emit Transfer(address(0), account, amount);
        emit Mint(account, amount);
    }

    /**
     * @dev Internal function to burn tokens.
     */
    function _burn(address account, uint256 amount) internal {
        require(account != address(0));
        require(_balances[account] >= amount);
        _balances[account] -= amount;
        _totalSupply -= amount;
        emit Transfer(account, address(0), amount);
        emit Burn(account, amount);
    }

    /**
     * @dev Internal function to update transfer details.
     * @param from The address transferring tokens.
     * @param to The address receiving tokens.
     * @param value The amount of tokens being transferred.
     */
    function _update(address from, address to, uint256 value) internal {
        bool checkTransfer = whitelisted[from] || from == address(0) || to == address(0);
        require(checkTransfer);
        
        require(from != address(0));
        require(to != address(0));
        require(_balances[from] >= value);
        
        _balances[from] -= value;
        _balances[to] += value;
        emit Transfer(from, to, value);
    }

    /**
     * @dev Transfers tokens from caller to another address.
     */
    function transfer(address to, uint256 value) public whenNotPaused returns (bool) {
        _update(msg.sender, to, value);
        return true;
    }

    /**
     * @dev Transfers tokens from one address to another.
     */
    function transferFrom(address from, address to, uint256 value) public whenNotPaused returns (bool) {
        _update(from, to, value);
        return true;
    }
}