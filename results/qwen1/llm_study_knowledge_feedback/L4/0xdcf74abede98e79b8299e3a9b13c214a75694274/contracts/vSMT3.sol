contract SmtVestingV3 {
    bytes32 public constant DEFAULT_ADMIN_ROLE = keccak256("DEFAULT_ADMIN_ROLE");
    bytes32 public constant PAUSER_ROLE = keccak256("PAUSER_ROLE");

    string public name;
    string public symbol;
    uint8 public decimals;
    uint64 public totalSupply;

    address public acceptedToken;
    uint64 public vestingStartTime;
    string public KYA;
    bool public paused;

    mapping(address => uint64) public balances;
    mapping(address => mapping(address => uint64)) public allowances;
    mapping(address => bool) public whitelisted;
    mapping(address => uint64) public claimedAmount;
    mapping(bytes32 => mapping(address => bool)) private roles;

    event Claim(address owner, uint64 amount);
    event AcceptedTokenSet(address _acceptedToken);
    event StartTimeSet(uint64 vestingStartTime);
    event WhitelistedAddress(address whitelisted);
    event Paused();
    event Unpaused();
    event Transfer(address from, address to, uint64 value);
    event Approval(address owner, address spender, uint64 value);

    @payer(payer)
    @space(10240)
    constructor(
        address _admin,
        address _SMT
    ) {
        require(_admin != address(0));
        require(_SMT != address(0));

        name = "Swarm Markets Vesting Token v3";
        symbol = "vSMT3";
        decimals = 18;
        acceptedToken = _SMT;

        emit AcceptedTokenSet(_SMT);

        roles[DEFAULT_ADMIN_ROLE][_admin] = true;
        roles[PAUSER_ROLE][_admin] = true;
    }

    modifier onlyRole(bytes32 role) {
        require(roles[role][tx.accounts.signer.key]);
        _;
    }

    modifier zeroAddressCheck(address _address) {
        require(_address != address(0));
        _;
    }

    modifier isDistributionTimeSet() {
        require(vestingStartTime > 0);
        _;
    }

    function hasRole(bytes32 role, address account) public view returns (bool) {
        return roles[role][account];
    }

    function balanceOf(address account) public view returns (uint64) {
        return balances[account];
    }

    function setKYA(string calldata _KYA) external onlyRole(DEFAULT_ADMIN_ROLE) {
        KYA = _KYA;
    }

    function setStartTime(uint64 _startTime) external onlyRole(DEFAULT_ADMIN_ROLE) {
        require(vestingStartTime == 0);
        require(_startTime >= block.timestamp);

        vestingStartTime = _startTime;
        emit StartTimeSet(_startTime);
    }

    function addWhitelistedAddress(address _address) external onlyRole(DEFAULT_ADMIN_ROLE) zeroAddressCheck(_address) {
        whitelisted[_address] = true;
        emit WhitelistedAddress(_address);
    }

    function deposit(uint64 _amount) external onlyRole(DEFAULT_ADMIN_ROLE) {
        address sender = tx.accounts.signer.key;
        _mint(sender, _amount);
    }

    function claim(uint64 amount) public isDistributionTimeSet {
        address sender = tx.accounts.signer.key;
        uint64 claimableAmount = amountToClaim(sender);
        require(amount > 0);
        require(claimableAmount >= amount);

        claimedAmount[sender] += amount;
        _burn(sender, amount);

        emit Claim(sender, amount);
    }

    function claimMaximumTokensPerMonth() external {
        address sender = tx.accounts.signer.key;
        claim(amountToClaim(sender));
    }

    function pause() external onlyRole(PAUSER_ROLE) {
        paused = true;
        emit Paused();
    }

    function unpause() external onlyRole(PAUSER_ROLE) {
        paused = false;
        emit Unpaused();
    }

    function amountToClaim(address account) public view returns (uint64 amount) {
        require(vestingStartTime > 0);

        uint64 initialBalance = balanceOf(account) + claimedAmount[account];
        uint64 ts = block.timestamp;

        if (ts >= vestingStartTime + (5 * 30 days)) {
            return initialBalance - claimedAmount[account];
        } else if (ts >= vestingStartTime + (4 * 30 days)) {
            return (initialBalance * 5) / 6 - claimedAmount[account];
        } else if (ts >= vestingStartTime + (3 * 30 days)) {
            return (initialBalance * 4) / 6 - claimedAmount[account];
        } else if (ts >= vestingStartTime + (2 * 30 days)) {
            return (initialBalance * 3) / 6 - claimedAmount[account];
        } else if (ts >= vestingStartTime + (30 days)) {
            return (initialBalance * 2) / 6 - claimedAmount[account];
        } else if (ts >= vestingStartTime) {
            return (initialBalance / 6) - claimedAmount[account];
        }
        return 0;
    }

    function getCurrentLockedAmount() external view returns (uint64 balanceOfAcceptedToken) {
        balanceOfAcceptedToken = 0;
    }

    function transfer(address to, uint64 value) public returns (bool) {
        _update(tx.accounts.signer.key, to, value);
        return true;
    }

    function approve(address spender, uint64 value) public returns (bool) {
        allowances[tx.accounts.signer.key][spender] = value;
        emit Approval(tx.accounts.signer.key, spender, value);
        return true;
    }

    function transferFrom(address from, address to, uint64 value) public returns (bool) {
        address spender = tx.accounts.signer.key;
        uint64 currentAllowance = allowances[from][spender];
        require(currentAllowance >= value);
        allowances[from][spender] = currentAllowance - value;
        _update(from, to, value);
        return true;
    }

    function _update(address from, address to, uint64 value) internal virtual {
        require(!paused || from == address(0) || to == address(0));
        bool checkTransfer = whitelisted[from] || from == address(0) || to == address(0);
        require(checkTransfer);

        if (from != address(0)) {
            require(balances[from] >= value);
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

    function _mint(address account, uint64 value) internal {
        _update(address(0), account, value);
    }

    function _burn(address account, uint64 value) internal {
        _update(account, address(0), value);
    }
}