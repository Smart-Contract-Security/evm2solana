// SPDX-License-Identifier: GPL-3.0-only
pragma solidity ^0.8.24;

error ZeroAddressError();
error StartTimeError();
error StartTimeSetError();
error StartTimeNotSetError();
error OnlyWhitelistedTransfersError();
error AmountToClaimTooBigError(uint256 amountToClaim);
error NothingToClaimError();
error AccounMustBePAUSER(address _account);
error Unauthorized();

interface IERC20 {
    function transferFrom(address from, address to, uint256 amount) external returns (bool);
    function transfer(address to, uint256 amount) external returns (bool);
    function balanceOf(address account) external view returns (uint256);
}

@program_id("SmtVestingV3111111111111111111111111111111111")
contract SmtVestingV3 {
    bytes32 public constant DEFAULT_ADMIN_ROLE = 0x0000000000000000000000000000000000000000000000000000000000000000;
    bytes32 public constant PAUSER_ROLE = keccak256("PAUSER_ROLE");

    @payer(payer)
    constructor(
        address payer,
        address _admin,
        IERC20 _SMT
    ) {
        if (_admin == address(0)) revert ZeroAddressError();
        if (address(_SMT) == address(0)) revert ZeroAddressError();

        acceptedToken = _SMT;
        name = "Swarm Markets Vesting Token v3";
        symbol = "vSMT3";
        decimals = 18;

        emit AcceptedTokenSet(_SMT);

        roles[DEFAULT_ADMIN_ROLE][_admin] = true;
        roles[PAUSER_ROLE][_admin] = true;
    }

    string public name;
    string public symbol;
    uint8 public decimals;
    uint256 public totalSupply;

    mapping(address => uint256) private balances;
    mapping(address => mapping(address => uint256)) private allowances;

    IERC20 public acceptedToken;
    uint256 public vestingStartTime;
    string public KYA;
    bool public paused;

    mapping(address => bool) public whitelisted;
    mapping(address => uint256) public claimedAmount;
    mapping(bytes32 => mapping(address => bool)) private roles;

    event Claim(address indexed owner, uint256 amount);
    event AcceptedTokenSet(IERC20 _acceptedToken);
    event StartTimeSet(uint256 vestingStartTime);
    event WhitelistedAddress(address whitelisted);
    event Transfer(address indexed from, address indexed to, uint256 value);
    event Approval(address indexed owner, address indexed spender, uint256 value);
    event Paused(address account);
    event Unpaused(address account);

    modifier zeroAddressCheck(address _address) {
        if (_address == address(0)) revert ZeroAddressError();
        _;
    }

    modifier isDistributionTimeSet() {
        if (vestingStartTime == 0) revert StartTimeNotSetError();
        _;
    }

    modifier onlyRole(bytes32 role) {
        if (!roles[role][msg.sender]) revert Unauthorized();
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

    function balanceOf(address account) public view returns (uint256) {
        return balances[account];
    }

    function allowance(address owner, address spender) public view returns (uint256) {
        return allowances[owner][spender];
    }

    function hasRole(bytes32 role, address account) public view returns (bool) {
        return roles[role][account];
    }

    function setKYA(string calldata _KYA) external onlyRole(DEFAULT_ADMIN_ROLE) {
        KYA = _KYA;
    }

    function setStartTime(uint256 _startTime) external onlyRole(DEFAULT_ADMIN_ROLE) {
        if (vestingStartTime > 0) revert StartTimeSetError();
        if (_startTime < block.timestamp) revert StartTimeError();

        vestingStartTime = _startTime;
        emit StartTimeSet(_startTime);
    }

    function addWhitelistedAddress(address _address) external onlyRole(DEFAULT_ADMIN_ROLE) zeroAddressCheck(_address) {
        whitelisted[_address] = true;
        emit WhitelistedAddress(_address);
    }

    function deposit(uint256 _amount) external onlyRole(DEFAULT_ADMIN_ROLE) {
        acceptedToken.transferFrom(msg.sender, address(this), _amount);
        _mint(msg.sender, _amount);
    }

    function claim(uint256 amount) public isDistributionTimeSet {
        uint256 claimableAmount = amountToClaim(msg.sender);
        if (amount == 0) revert NothingToClaimError();
        if (claimableAmount < amount) revert AmountToClaimTooBigError(amount);

        claimedAmount[msg.sender] += amount;
        _burn(msg.sender, amount);

        acceptedToken.transfer(msg.sender, amount);

        emit Claim(msg.sender, amount);
    }

    function claimMaximumTokensPerMonth() external {
        claim(amountToClaim(msg.sender));
    }

    function pause() external onlyRole(PAUSER_ROLE) whenNotPaused {
        paused = true;
        emit Paused(msg.sender);
    }

    function unpause() external onlyRole(PAUSER_ROLE) whenPaused {
        paused = false;
        emit Unpaused(msg.sender);
    }

    function amountToClaim(address account) public view returns (uint256 amount) {
        if (vestingStartTime == 0) revert StartTimeNotSetError();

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

    function getCurrentLockedAmount() external view returns (uint256 balanceOfAcceptedToken) {
        balanceOfAcceptedToken = acceptedToken.balanceOf(address(this));
    }

    function approve(address spender, uint256 amount) public whenNotPaused returns (bool) {
        allowances[msg.sender][spender] = amount;
        emit Approval(msg.sender, spender, amount);
        return true;
    }

    function transfer(address to, uint256 amount) public whenNotPaused returns (bool) {
        _update(msg.sender, to, amount);
        return true;
    }

    function transferFrom(address from, address to, uint256 amount) public whenNotPaused returns (bool) {
        uint256 currentAllowance = allowances[from][msg.sender];
        require(currentAllowance >= amount, "ERC20: insufficient allowance");
        allowances[from][msg.sender] = currentAllowance - amount;
        _update(from, to, amount);
        return true;
    }

    function _update(address from, address to, uint256 value) internal virtual {
        bool checkTransfer = whitelisted[from] || from == address(0) || to == address(0);
        if (!checkTransfer) revert OnlyWhitelistedTransfersError();

        if (from != address(0)) {
            require(balances[from] >= value, "ERC20: transfer amount exceeds balance");
            balances[from] -= value;
        } else {
            totalSupply += value;
        }

        if (to != address(0)) {
            balances[to] += value;
        } else {
            totalSupply -= value;
        }

        emit Transfer(from, to, value);
    }

    function _mint(address account, uint256 amount) internal {
        require(account != address(0), "ERC20: mint to the zero address");
        _update(address(0), account, amount);
    }

    function _burn(address account, uint256 amount) internal {
        require(account != address(0), "ERC20: burn from the zero address");
        _update(account, address(0), amount);
    }

    function _grantRole(bytes32 role, address account) internal {
        roles[role][account] = true;
    }
}