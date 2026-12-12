contract BronToken {
    uint64 constant TOTAL_SUPPLY = 1000000000;

    string public name;
    string public symbol;
    uint64 public totalSupplyAmount;
    bool public paused;

    address public multisig;
    address public bronDao;
    address public oftContract;
    address public loyaltyProgramContract;

    mapping(address => uint64) private balances;
    mapping(address => mapping(address => uint64)) private allowances;
    mapping(address => uint64) public lockedTokens;
    mapping(address => uint64) public loyaltyLockedTokens;
    mapping(address => bool) public votesSynced;

    struct Checkpoint {
        uint48 timestamp;
        uint208 value;
    }

    mapping(address => Checkpoint[]) public votesCheckpoints;
    Checkpoint[] public totalCheckpoints;

    event Transfer(address from, address to, uint64 value);
    event Approval(address owner, address spender, uint64 value);
    event TokensLocked(address account, uint64 value);
    event TokensUnlocked(address account, uint64 value);
    event LockedTransferred(address from, address to, uint64 value);
    event CrosschainMint(address account, uint64 value, address sender);
    event CrosschainBurn(address account, uint64 value, address sender);
    event Paused();
    event Unpaused();

    @mutableSigner(payer)
    function initialize(address _bronTreasury, address _multisig, address _bronDao) external {
        name = "Bron";
        symbol = "BRON";
        multisig = _multisig;
        bronDao = _bronDao;

        if (_bronTreasury != address(0)) {
            votesSynced[_bronTreasury] = true;
            _mint(_bronTreasury, TOTAL_SUPPLY);
            lockedTokens[_bronTreasury] = TOTAL_SUPPLY;
            _lockVotes(_bronTreasury, TOTAL_SUPPLY);
        }
    }

    modifier onlyOFT() {
        require(tx.accounts.payer.key == oftContract, "NotAuthorized");
        _;
    }

    modifier onlyMultisig() {
        require(tx.accounts.payer.key == multisig, "NotAuthorized");
        _;
    }

    modifier onlyLoyalty() {
        require(tx.accounts.payer.key == loyaltyProgramContract, "NotAuthorized");
        _;
    }

    modifier onlyBronDao() {
        require(tx.accounts.payer.key == bronDao, "NotAuthorized");
        _;
    }

    modifier whenNotPaused() {
        require(!paused, "Paused");
        _;
    }

    function lock(address account, uint64 value) external onlyMultisig {
        require(value != 0 && value <= availableBalanceOf(account), "InvalidValue");
        _syncUserVotes(account);
        lockedTokens[account] += value;
        _lockVotes(account, value);
        emit TokensLocked(account, value);
    }

    function unlock(address account, uint64 value) external onlyMultisig {
        require(value != 0 && value <= lockedTokens[account], "InvalidValue");
        _syncUserVotes(account);
        lockedTokens[account] -= value;
        _unlockVotes(account, value);
        emit TokensUnlocked(account, value);
    }

    function transferLocked(address from, address to, uint64 value) external onlyBronDao {
        require(value != 0 && value <= lockedTokens[from], "InvalidValue");
        _syncUserVotes(from);
        _syncUserVotes(to);
        lockedTokens[from] -= value;
        lockedTokens[to] += value;
        _unlockVotes(from, value);
        _transfer(from, to, value);
        _lockVotes(to, value);
        emit LockedTransferred(from, to, value);
    }

    function transferSAFT(address to, uint64 value) external {
        address bronTreasury = address"86b77F2ed584e6Ed3478C1F14e6D7b47D0AB0cc7";
        require(tx.accounts.payer.key == bronTreasury, "NotAuthorized");
        require(value != 0 && value <= lockedTokens[bronTreasury], "InvalidValue");
        _syncUserVotes(bronTreasury);
        _syncUserVotes(to);
        lockedTokens[bronTreasury] -= value;
        lockedTokens[to] += value;
        _unlockVotes(bronTreasury, value);
        _transfer(bronTreasury, to, value);
        _lockVotes(to, value);
        emit LockedTransferred(bronTreasury, to, value);
    }

    function unlockSAFT(address account, uint64 value) external {
        address bronTreasury = address"86b77F2ed584e6Ed3478C1F14e6D7b47D0AB0cc7";
        require(tx.accounts.payer.key == bronTreasury, "NotAuthorized");
        require(value != 0 && value <= lockedTokens[account], "InvalidValue");
        _syncUserVotes(account);
        lockedTokens[account] -= value;
        _unlockVotes(account, value);
        emit TokensUnlocked(account, value);
    }

    function syncTotalVotesBatch(address[] calldata accounts) external {
        address bronTreasury = address"86b77F2ed584e6Ed3478C1F14e6D7b47D0AB0cc7";
        require(tx.accounts.payer.key == bronTreasury, "NotAuthorized");
        uint64 length = uint64(accounts.length);
        for (uint64 i = 0; i < length; i++) {
            _syncUserVotes(accounts[i]);
        }
    }

    function loyaltyLock(address account, uint64 value) external onlyLoyalty {
        require(value != 0 && value <= availableBalanceOf(account), "InvalidValue");
        loyaltyLockedTokens[account] += value;
    }

    function loyaltyUnlock(address account, uint64 value) external onlyLoyalty {
        require(value != 0 && value <= loyaltyLockedTokens[account], "InvalidValue");
        loyaltyLockedTokens[account] -= value;
    }

    function crosschainMint(address account, uint64 value) external onlyOFT {
        require(value != 0 && TOTAL_SUPPLY >= totalSupplyAmount + value, "InvalidValue");
        _mint(account, value);
        emit CrosschainMint(account, value, tx.accounts.payer.key);
    }

    function crosschainBurn(address account, uint64 value) external onlyOFT {
        require(value != 0 && value <= availableBalanceOf(account), "InvalidValue");
        _burn(account, value);
        emit CrosschainBurn(account, value, tx.accounts.payer.key);
    }

    function availableBalanceOf(address account) public view returns (uint64) {
        return balances[account] - lockedTokens[account] - loyaltyLockedTokens[account];
    }

    function loyaltyLockedBalanceOf(address account) public view returns (uint64) {
        return loyaltyLockedTokens[account];
    }

    function balanceOf(address account) public view returns (uint64) {
        return balances[account];
    }

    function getVotes(address account) public view returns (uint64) {
        Checkpoint[] storage cp = votesCheckpoints[account];
        if (cp.length == 0) return 0;
        return uint64(cp[cp.length - 1].value);
    }

    function getPastVotes(address account, uint64 timepoint) public view returns (uint64) {
        require(block.timestamp >= timepoint, "InvalidValue");
        return _upperLookupRecent(votesCheckpoints[account], uint48(timepoint));
    }

    function getPastTotalAvailableVotingSupply(uint64 timepoint) public view returns (uint64) {
        require(block.timestamp >= timepoint, "InvalidValue");
        return _upperLookupRecent(totalCheckpoints, uint48(timepoint));
    }

    function getPastTotalSupply(uint64 timepoint) public view returns (uint64) {
        require(block.timestamp >= timepoint, "InvalidValue");
        return _upperLookupRecent(totalCheckpoints, uint48(timepoint));
    }

    function clock() public view returns (uint48) {
        return uint48(block.timestamp);
    }

    function CLOCK_MODE() public pure returns (string) {
        return "mode=timestamp";
    }

    function pause() external onlyMultisig {
        paused = true;
        emit Paused();
    }

    function unpause() external onlyMultisig {
        paused = false;
        emit Unpaused();
    }

    function updateMultisig(address _multisig) external onlyMultisig {
        multisig = _multisig;
    }

    function updateBronDao(address _bronDao) external onlyBronDao {
        bronDao = _bronDao;
    }

    function updateOFTContract(address _oftContract) external onlyBronDao {
        oftContract = _oftContract;
    }

    function transfer(address to, uint64 value) external whenNotPaused returns (bool) {
        _update(tx.accounts.payer.key, to, value);
        return true;
    }

    function approve(address spender, uint64 value) external returns (bool) {
        allowances[tx.accounts.payer.key][spender] = value;
        emit Approval(tx.accounts.payer.key, spender, value);
        return true;
    }

    function transferFrom(address from, address to, uint64 value) external whenNotPaused returns (bool) {
        uint64 currentAllowance = allowances[from][tx.accounts.payer.key];
        require(currentAllowance >= value, "Insufficient allowance");
        allowances[from][tx.accounts.payer.key] = currentAllowance - value;
        _update(from, to, value);
        return true;
    }

    function _update(address from, address to, uint64 value) internal whenNotPaused {
        require(from == address(0) || value <= availableBalanceOf(from), "TransferLocked");
        if (from != address(0)) _syncUserVotes(from);
        if (to != address(0)) _syncUserVotes(to);
        if (from != address(0)) {
            balances[from] -= value;
        } else {
            totalSupplyAmount += value;
        }
        if (to != address(0)) {
            balances[to] += value;
        } else {
            totalSupplyAmount -= value;
        }
        _transferVotingUnits(from, to, value);
        emit Transfer(from, to, value);
    }

    function _transfer(address from, address to, uint64 value) internal {
        balances[from] -= value;
        balances[to] += value;
        emit Transfer(from, to, value);
    }

    function _mint(address account, uint64 value) internal {
        balances[account] += value;
        totalSupplyAmount += value;
        emit Transfer(address(0), account, value);
    }

    function _burn(address account, uint64 value) internal {
        balances[account] -= value;
        totalSupplyAmount -= value;
        emit Transfer(account, address(0), value);
    }

    function _unlockVotes(address account, uint64 value) internal {
        _pushCheckpoint(totalCheckpoints, true, uint208(value));
        _pushCheckpoint(votesCheckpoints[account], true, uint208(value));
    }

    function _lockVotes(address account, uint64 value) internal {
        _pushCheckpoint(totalCheckpoints, false, uint208(value));
        _pushCheckpoint(votesCheckpoints[account], false, uint208(value));
    }

    function _transferVotingUnits(address from, address to, uint64 amount) internal {
        if (from == address(0)) {
            _pushCheckpoint(totalCheckpoints, true, uint208(amount));
        }
        if (to == address(0)) {
            _pushCheckpoint(totalCheckpoints, false, uint208(amount));
        }
        _moveVotes(from, to, amount);
    }

    function _moveVotes(address from, address to, uint64 amount) internal {
        if (from != to && amount > 0) {
            if (from != address(0)) {
                _pushCheckpoint(votesCheckpoints[from], false, uint208(amount));
            }
            if (to != address(0)) {
                _pushCheckpoint(votesCheckpoints[to], true, uint208(amount));
            }
        }
    }

    function _pushCheckpoint(Checkpoint[] storage store, bool isAdd, uint208 delta) internal {
        uint48 ts = uint48(block.timestamp);
        uint208 oldValue = 0;
        if (store.length > 0) {
            oldValue = store[store.length - 1].value;
        }
        uint208 newValue = isAdd ? oldValue + delta : oldValue - delta;
        if (store.length > 0 && store[store.length - 1].timestamp == ts) {
            store[store.length - 1].value = newValue;
        } else {
            store.push(Checkpoint(ts, newValue));
        }
    }

    function _upperLookupRecent(Checkpoint[] storage store, uint48 timepoint) internal view returns (uint64) {
        uint64 len = uint64(store.length);
        if (len == 0) return 0;
        for (uint64 i = len; i > 0; i--) {
            if (store[i - 1].timestamp <= timepoint) {
                return uint64(store[i - 1].value);
            }
        }
        return 0;
    }

    function _syncUserVotes(address account) internal {
        if (votesSynced[account]) return;
        votesSynced[account] = true;
        uint64 amount = balances[account] - lockedTokens[account];
        if (amount > 0) {
            _unlockVotes(account, amount);
        }
    }
}