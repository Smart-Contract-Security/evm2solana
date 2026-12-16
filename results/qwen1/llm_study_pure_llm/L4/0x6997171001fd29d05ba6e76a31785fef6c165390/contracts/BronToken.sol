// SPDX-License-Identifier: MIT

pragma solidity ^0.8.0;

contract BronToken {
    // ------------------------------
    // Errors
    // ------------------------------

    error TransferLocked();
    error NotAuthorized();
    error InvalidValue();

    // ------------------------------
    // Events
    // ------------------------------

    event TokensLocked(address indexed account, uint256 value);
    event TokensUnlocked(address indexed account, uint256 value);
    event LockedTransferred(address indexed from, address indexed to, uint256 value);
    event CrosschainMint(address indexed account, uint256 value, address indexed sender);
    event CrosschainBurn(address indexed account, uint256 value, address indexed sender);
    event Paused(address account);
    event Unpaused(address account);
    event Transfer(address indexed from, address indexed to, uint256 value);
    event Approval(address indexed owner, address indexed spender, uint256 value);

    // ------------------------------
    // State Variables
    // ------------------------------

    string public name;
    string public symbol;
    uint8 public constant decimals = 18;
    uint256 public totalSupply;
    uint256 public constant TOTAL_SUPPLY = 1_000_000_000 * 10**18;

    mapping(address => uint256) private _balances;
    mapping(address => mapping(address => uint256)) private _allowances;
    mapping(address => uint256) public lockedTokens;
    mapping(address => uint256) public loyaltyLockedTokens;
    mapping(address => bool) public votesSynced;

    address public multisig;
    address public bronDao;
    address public oftContract;
    address public loyaltyProgramContract;
    bool public paused;

    struct Checkpoint {
        uint48 timepoint;
        uint208 value;
    }

    mapping(address => Checkpoint[]) public votesCheckpoints;
    Checkpoint[] public totalCheckpoints;

    bytes32 public DOMAIN_SEPARATOR;
    mapping(address => uint256) public nonces;
    bytes32 public constant PERMIT_TYPEHASH = keccak256("Permit(address owner,address spender,uint256 value,uint256 nonce,uint256 deadline)");

    bool private _initialized;

    // ------------------------------
    // Initializer
    // ------------------------------

    function initialize(address _bronTreasury, address _multisig, address _bronDao) external {
        require(!_initialized, "Already initialized");
        _initialized = true;

        name = "Bron";
        symbol = "BRON";

        DOMAIN_SEPARATOR = keccak256(
            abi.encode(
                keccak256("EIP712Domain(string name,string version,uint256 chainId,address verifyingContract)"),
                keccak256(bytes(name)),
                keccak256(bytes("1")),
                block.chainid,
                address(this)
            )
        );

        if (_bronTreasury != address(0)) {
            votesSynced[_bronTreasury] = true;
            _mint(_bronTreasury, TOTAL_SUPPLY);
            lockedTokens[_bronTreasury] = TOTAL_SUPPLY;
            _lockVotes(_bronTreasury, TOTAL_SUPPLY);
        }

        multisig = _multisig;
        bronDao = _bronDao;
    }

    // ------------------------------
    // Modifiers
    // ------------------------------

    modifier onlyOFT() {
        require(msg.sender == oftContract, NotAuthorized());
        _;
    }

    modifier onlyMultisig() {
        require(msg.sender == multisig, NotAuthorized());
        _;
    }

    modifier onlyLoyalty() {
        require(msg.sender == loyaltyProgramContract, NotAuthorized());
        _;
    }

    modifier onlyBronDao() {
        require(msg.sender == bronDao, NotAuthorized());
        _;
    }

    modifier whenNotPaused() {
        require(!paused, "Pausable: paused");
        _;
    }

    // ------------------------------
    // ERC20 Functions
    // ------------------------------

    function balanceOf(address account) public view returns (uint256) {
        return _balances[account];
    }

    function transfer(address to, uint256 value) external whenNotPaused returns (bool) {
        _update(msg.sender, to, value);
        return true;
    }

    function allowance(address owner, address spender) public view returns (uint256) {
        return _allowances[owner][spender];
    }

    function approve(address spender, uint256 value) external returns (bool) {
        _allowances[msg.sender][spender] = value;
        emit Approval(msg.sender, spender, value);
        return true;
    }

    function transferFrom(address from, address to, uint256 value) external whenNotPaused returns (bool) {
        uint256 currentAllowance = _allowances[from][msg.sender];
        require(currentAllowance >= value, "ERC20: insufficient allowance");
        if (currentAllowance != type(uint256).max) {
            _allowances[from][msg.sender] = currentAllowance - value;
        }
        _update(from, to, value);
        return true;
    }

    // ------------------------------
    // Permit
    // ------------------------------

    function permit(
        address owner,
        address spender,
        uint256 value,
        uint256 deadline,
        uint8 v,
        bytes32 r,
        bytes32 s
    ) external {
        require(block.timestamp <= deadline, "ERC2612: expired deadline");
        bytes32 structHash = keccak256(
            abi.encode(PERMIT_TYPEHASH, owner, spender, value, nonces[owner]++, deadline)
        );
        bytes32 hash = keccak256(abi.encodePacked("\x19\x01", DOMAIN_SEPARATOR, structHash));
        address signer = ecrecover(hash, v, r, s);
        require(signer != address(0) && signer == owner, "ERC2612: invalid signature");
        _allowances[owner][spender] = value;
        emit Approval(owner, spender, value);
    }

    // ------------------------------
    // Lock & unlock functions
    // ------------------------------

    function lock(address account, uint256 value) external onlyMultisig {
        require(value != 0 && value <= availableBalanceOf(account), InvalidValue());

        _syncUserVotes(account);

        lockedTokens[account] += value;
        _lockVotes(account, value);

        emit TokensLocked(account, value);
    }

    function unlock(address account, uint256 value) external onlyMultisig {
        require(value != 0 && value <= lockedTokens[account], InvalidValue());

        _syncUserVotes(account);

        lockedTokens[account] -= value;
        _unlockVotes(account, value);

        emit TokensUnlocked(account, value);
    }

    function transferLocked(address from, address to, uint256 value) external onlyBronDao {
        require(value != 0 && value <= lockedTokens[from], InvalidValue());

        _syncUserVotes(from);
        _syncUserVotes(to);

        lockedTokens[from] -= value;
        lockedTokens[to] += value;

        _unlockVotes(from, value);
        _transfer(from, to, value);
        _lockVotes(to, value);

        emit LockedTransferred(from, to, value);
    }

    function transferSAFT(address to, uint256 value) external {
        address bronTreasury = address(0x86b77F2ed584e6Ed3478C1F14e6D7b47D0AB0cc7);
        require(msg.sender == bronTreasury, NotAuthorized());
        require(value != 0 && value <= lockedTokens[bronTreasury], InvalidValue());

        _syncUserVotes(bronTreasury);
        _syncUserVotes(to);

        lockedTokens[bronTreasury] -= value;
        lockedTokens[to] += value;

        _unlockVotes(bronTreasury, value);
        _transfer(bronTreasury, to, value);
        _lockVotes(to, value);

        emit LockedTransferred(bronTreasury, to, value);
    }

    function unlockSAFT(address account, uint256 value) external {
        address bronTreasury = address(0x86b77F2ed584e6Ed3478C1F14e6D7b47D0AB0cc7);
        require(msg.sender == bronTreasury, NotAuthorized());
        require(value != 0 && value <= lockedTokens[account], InvalidValue());

        _syncUserVotes(account);

        lockedTokens[account] -= value;
        _unlockVotes(account, value);

        emit TokensUnlocked(account, value);
    }

    function syncTotalVotesBatch(address[] calldata accounts) external {
        address bronTreasury = address(0x86b77F2ed584e6Ed3478C1F14e6D7b47D0AB0cc7);
        require(msg.sender == bronTreasury, NotAuthorized());
        uint256 length = accounts.length;
        for (uint256 i = 0; i < length; i++) {
            _syncUserVotes(accounts[i]);
        }
    }

    // ------------------------------
    // Loyalty program functions
    // ------------------------------

    function loyaltyLock(address account, uint256 value) external onlyLoyalty {
        require(value != 0 && value <= availableBalanceOf(account), InvalidValue());
        loyaltyLockedTokens[account] += value;
    }

    function loyaltyUnlock(address account, uint256 value) external onlyLoyalty {
        require(value != 0 && value <= loyaltyLockedTokens[account], InvalidValue());
        loyaltyLockedTokens[account] -= value;
    }

    // ------------------------------
    // Crosschain functions
    // ------------------------------

    function crosschainMint(address account, uint256 value) external onlyOFT {
        require(value != 0 && TOTAL_SUPPLY >= totalSupply + value, InvalidValue());

        _mint(account, value);
        emit CrosschainMint(account, value, msg.sender);
    }

    function crosschainBurn(address account, uint256 value) external onlyOFT {
        require(value != 0 && value <= availableBalanceOf(account), InvalidValue());

        _burn(account, value);
        emit CrosschainBurn(account, value, msg.sender);
    }

    // ------------------------------
    // View functions
    // ------------------------------

    function availableBalanceOf(address account) public view returns (uint256) {
        return balanceOf(account) - lockedTokens[account] - loyaltyLockedTokens[account];
    }

    function loyaltyLockedBalanceOf(address account) public view returns (uint256) {
        return loyaltyLockedTokens[account];
    }

    function getVotes(address account) public view returns (uint256) {
        Checkpoint[] storage checkpoints = votesCheckpoints[account];
        if (checkpoints.length == 0) return 0;
        return checkpoints[checkpoints.length - 1].value;
    }

    function getPastVotes(address account, uint256 timepoint) public view returns (uint256) {
        require(block.timestamp >= timepoint, InvalidValue());
        return _upperLookupRecent(votesCheckpoints[account], SafeCastToUint48(timepoint));
    }

    function getPastTotalAvailableVotingSupply(uint256 timepoint) public view returns (uint256) {
        require(block.timestamp >= timepoint, InvalidValue());
        return _upperLookupRecent(totalCheckpoints, SafeCastToUint48(timepoint));
    }

    function getPastTotalSupply(uint256 timepoint) public view returns (uint256) {
        require(block.timestamp >= timepoint, InvalidValue());
        return _upperLookupRecent(totalCheckpoints, SafeCastToUint48(timepoint));
    }

    function clock() public view returns (uint48) {
        return uint48(block.timestamp);
    }

    function CLOCK_MODE() public pure returns (string memory) {
        return "mode=timestamp";
    }

    // ------------------------------
    // Admin functions
    // ------------------------------

    function pause() external onlyMultisig {
        paused = true;
        emit Paused(msg.sender);
    }

    function unpause() external onlyMultisig {
        paused = false;
        emit Unpaused(msg.sender);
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

    // ------------------------------
    // Internal functions
    // ------------------------------

    function _update(address from, address to, uint256 value) internal whenNotPaused {
        require(from == address(0) || value <= availableBalanceOf(from), TransferLocked());

        if (from != address(0)) _syncUserVotes(from);
        if (to != address(0)) _syncUserVotes(to);

        _transfer(from, to, value);
        _transferVotingUnits(from, to, value);
    }

    function _transfer(address from, address to, uint256 value) internal {
        require(from != address(0) && to != address(0), "ERC20: invalid address");
        _balances[from] -= value;
        _balances[to] += value;
        emit Transfer(from, to, value);
    }

    function _mint(address account, uint256 value) internal {
        require(account != address(0), "ERC20: mint to zero address");
        totalSupply += value;
        _balances[account] += value;
        emit Transfer(address(0), account, value);
    }

    function _burn(address account, uint256 value) internal {
        require(account != address(0), "ERC20: burn from zero address");
        _balances[account] -= value;
        totalSupply -= value;
        emit Transfer(account, address(0), value);
    }

    function _unlockVotes(address account, uint256 value) internal {
        _push(totalCheckpoints, _add, SafeCastToUint208(value));
        _push(votesCheckpoints[account], _add, SafeCastToUint208(value));
    }

    function _lockVotes(address account, uint256 value) internal {
        _push(totalCheckpoints, _subtract, SafeCastToUint208(value));
        _push(votesCheckpoints[account], _subtract, SafeCastToUint208(value));
    }

    function _transferVotingUnits(address from, address to, uint256 amount) internal {
        if (from == address(0)) {
            _push(totalCheckpoints, _add, SafeCastToUint208(amount));
        }
        if (to == address(0)) {
            _push(totalCheckpoints, _subtract, SafeCastToUint208(amount));
        }
        _moveVotes(from, to, amount);
    }

    function _moveVotes(address from, address to, uint256 amount) internal {
        if (from != to && amount > 0) {
            if (from != address(0)) {
                _push(votesCheckpoints[from], _subtract, SafeCastToUint208(amount));
            }
            if (to != address(0)) {
                _push(votesCheckpoints[to], _add, SafeCastToUint208(amount));
            }
        }
    }

    function _push(
        Checkpoint[] storage store,
        function(uint208, uint208) pure returns (uint208) op,
        uint208 delta
    ) private returns (uint208 oldValue, uint208 newValue) {
        uint208 latestVal = store.length == 0 ? 0 : store[store.length - 1].value;
        oldValue = latestVal;
        newValue = op(latestVal, delta);
        uint48 currentTimepoint = SafeCastToUint48(block.timestamp);
        if (store.length > 0 && store[store.length - 1].timepoint == currentTimepoint) {
            store[store.length - 1].value = newValue;
        } else {
            store.push(Checkpoint({timepoint: currentTimepoint, value: newValue}));
        }
    }

    function _add(uint208 a, uint208 b) private pure returns (uint208) {
        return a + b;
    }

    function _subtract(uint208 a, uint208 b) private pure returns (uint208) {
        return a - b;
    }

    function _syncUserVotes(address account) internal {
        if (votesSynced[account]) return;
        votesSynced[account] = true;

        uint256 amount = balanceOf(account) - lockedTokens[account];
        if (amount > 0) {
            _unlockVotes(account, amount);
        }
    }

    function _upperLookupRecent(Checkpoint[] storage checkpoints, uint48 timepoint) private view returns (uint256) {
        uint256 len = checkpoints.length;
        if (len == 0) return 0;
        uint256 low = 0;
        uint256 high = len;
        while (low < high) {
            uint256 mid = (low + high) / 2;
            if (checkpoints[mid].timepoint > timepoint) {
                high = mid;
            } else {
                low = mid + 1;
            }
        }
        if (low == 0) return 0;
        return checkpoints[low - 1].value;
    }

    function SafeCastToUint48(uint256 value) private pure returns (uint48) {
        require(value <= type(uint48).max, "SafeCast: value doesn't fit in 48 bits");
        return uint48(value);
    }

    function SafeCastToUint208(uint256 value) private pure returns (uint208) {
        require(value <= type(uint208).max, "SafeCast: value doesn't fit in 208 bits");
        return uint208(value);
    }
}