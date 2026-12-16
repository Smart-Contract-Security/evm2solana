// SPDX-License-Identifier: GPL-3.0-only
pragma solidity ^0.8.24;

interface IERC20 {
    function totalSupply() external view returns (uint256);
    function balanceOf(address account) external view returns (uint256);
    function transfer(address to, uint256 amount) external returns (bool);
    function allowance(address owner, address spender) external view returns (uint256);
    function approve(address spender, uint256 amount) external returns (bool);
    function transferFrom(address from, address to, uint256 amount) external returns (bool);
}

@program_id("SmtVestingV31111111111111111111111111")
contract SmtVestingV3 {
    bytes32 public constant DEFAULT_ADMIN_ROLE = 0x00;
    bytes32 public constant PAUSER_ROLE = keccak256("PAUSER_ROLE");

    @payer(payer)
    @space(512)
    constructor(
        address payer,
        address _admin,
        address _SMT
    ) {
        require(_admin != address(0), "ZeroAddressError");
        require(_SMT != address(0), "ZeroAddressError");
        acceptedToken = _SMT;
        emit AcceptedTokenSet(_SMT);
        hasRole[DEFAULT_ADMIN_ROLE][_admin] = true;
        hasRole[PAUSER_ROLE][_admin] = true;
    }

    address public acceptedToken;
    uint256 public vestingStartTime;
    string public KYA;
    bool private _paused;

    mapping(address => bool) public whitelisted;
    mapping(address => uint256) public claimedAmount;
    mapping(bytes32 => mapping(address => bool)) public hasRole;

    mapping(address => uint256) private _balances;
    mapping(address => mapping(address => uint256)) private _allowances;
    uint256 private _totalSupply;
    string private _name;
    string private _symbol;

    event Claim(address indexed owner, uint256 amount);
    event AcceptedTokenSet(address _acceptedToken);
    event StartTimeSet(uint256 vestingStartTime);
    event WhitelistedAddress(address whitelisted);
    event Paused(address account);
    event Unpaused(address account);
    event Transfer(address indexed from, address indexed to, uint256 value);
    event Approval(address indexed owner, address indexed spender, uint256 value);
    event RoleGranted(bytes32 indexed role, address indexed account, address indexed sender);

    modifier zeroAddressCheck(address _address) {
        require(_address != address(0), "ZeroAddressError");
        _;
    }

    modifier isDistributionTimeSet() {
        require(vestingStartTime > 0, "StartTimeNotSetError");
        _;
    }

    modifier onlyRole(bytes32 role) {
        require(hasRole[role][tx.accounts.signer.key], "Unauthorized");
        _;
    }

    modifier whenNotPaused() {
        require(!_paused, "Paused");
        _;
    }

    modifier whenPaused() {
        require(_paused, "NotPaused");
        _;
    }

    function name() public view returns (string memory) {
        return "Swarm Markets Vesting Token v3";
    }

    function symbol() public view returns (string memory) {
        return "vSMT3";
    }

    function decimals() public pure returns (uint8) {
        return 18;
    }

    function totalSupply() public view returns (uint256) {
        return _totalSupply;
    }

    function balanceOf(address account) public view returns (uint256) {
        return _balances[account];
    }

    function paused() public view returns (bool) {
        return _paused;
    }

    function setKYA(string calldata _KYA) external onlyRole(DEFAULT_ADMIN_ROLE) {
        KYA = _KYA;
    }

    function setStartTime(uint256 _startTime) external onlyRole(DEFAULT_ADMIN_ROLE) {
        require(vestingStartTime == 0, "StartTimeSetError");
        require(_startTime >= block.timestamp, "StartTimeError");
        vestingStartTime = _startTime;
        emit StartTimeSet(_startTime);
    }

    function addWhitelistedAddress(address _address) external onlyRole(DEFAULT_ADMIN_ROLE) zeroAddressCheck(_address) {
        whitelisted[_address] = true;
        emit WhitelistedAddress(_address);
    }

    function deposit(uint256 _amount, address tokenAccount, address signerTokenAccount) external onlyRole(DEFAULT_ADMIN_ROLE) {
        IERC20(acceptedToken).transferFrom(signerTokenAccount, tokenAccount, _amount);
        _mint(tx.accounts.signer.key, _amount);
    }

    function claim(uint256 amount, address tokenAccount) public isDistributionTimeSet {
        uint256 claimableAmount = amountToClaim(tx.accounts.signer.key);
        require(amount > 0, "NothingToClaimError");
        require(claimableAmount >= amount, "AmountToClaimTooBigError");

        claimedAmount[tx.accounts.signer.key] += amount;
        _burn(tx.accounts.signer.key, amount);

        IERC20(acceptedToken).transfer(tokenAccount, amount);

        emit Claim(tx.accounts.signer.key, amount);
    }

    function claimMaximumTokensPerMonth(address tokenAccount) external {
        claim(amountToClaim(tx.accounts.signer.key), tokenAccount);
    }

    function pause() external onlyRole(PAUSER_ROLE) {
        _pause();
    }

    function unpause() external onlyRole(PAUSER_ROLE) {
        _unpause();
    }

    function amountToClaim(address account) public view returns (uint256 amount) {
        require(vestingStartTime > 0, "StartTimeNotSetError");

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

    function getCurrentLockedAmount(address tokenAccount) external view returns (uint256 balanceOfAcceptedToken) {
        balanceOfAcceptedToken = IERC20(acceptedToken).balanceOf(tokenAccount);
    }

    function transfer(address to, uint256 value) public whenNotPaused returns (bool) {
        _update(tx.accounts.signer.key, to, value);
        return true;
    }

    function allowance(address owner, address spender) public view returns (uint256) {
        return _allowances[owner][spender];
    }

    function approve(address spender, uint256 value) public whenNotPaused returns (bool) {
        _approve(tx.accounts.signer.key, spender, value);
        return true;
    }

    function transferFrom(address from, address to, uint256 value) public whenNotPaused returns (bool) {
        uint256 currentAllowance = _allowances[from][tx.accounts.signer.key];
        require(currentAllowance >= value, "InsufficientAllowance");
        unchecked {
            _approve(from, tx.accounts.signer.key, currentAllowance - value);
        }
        _update(from, to, value);
        return true;
    }

    function _approve(address owner, address spender, uint256 value) internal {
        require(owner != address(0), "ZeroAddress");
        require(spender != address(0), "ZeroAddress");
        _allowances[owner][spender] = value;
        emit Approval(owner, spender, value);
    }

    function _update(address from, address to, uint256 value) internal virtual {
        bool checkTransfer = whitelisted[from] || from == address(0) || to == address(0);
        require(checkTransfer, "OnlyWhitelistedTransfersError");

        if (from == address(0)) {
            _totalSupply += value;
        } else {
            require(_balances[from] >= value, "InsufficientBalance");
            unchecked {
                _balances[from] -= value;
            }
        }

        if (to == address(0)) {
            unchecked {
                _totalSupply -= value;
            }
        } else {
            unchecked {
                _balances[to] += value;
            }
        }

        emit Transfer(from, to, value);
    }

    function _mint(address account, uint256 value) internal {
        require(account != address(0), "ZeroAddress");
        _update(address(0), account, value);
    }

    function _burn(address account, uint256 value) internal {
        require(account != address(0), "ZeroAddress");
        _update(account, address(0), value);
    }

    function _pause() internal whenNotPaused {
        _paused = true;
        emit Paused(tx.accounts.signer.key);
    }

    function _unpause() internal whenPaused {
        _paused = false;
        emit Unpaused(tx.accounts.signer.key);
    }

    function _grantRole(bytes32 role, address account) internal {
        hasRole[role][account] = true;
        emit RoleGranted(role, account, tx.accounts.signer.key);
    }
}