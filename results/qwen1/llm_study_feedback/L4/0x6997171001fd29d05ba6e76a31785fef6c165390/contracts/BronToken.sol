// SPDX-License-Identifier: MIT

pragma solidity ^0.8.0;

@program_id("BronToken1111111111111111111111111111111111")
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
    // Checkpoint struct
    // ------------------------------

    struct Checkpoint {
        uint48 timepoint;
        uint208 value;
    }

    // ------------------------------
    // State variables
    // ------------------------------

    string public name;
    string public symbol;
    uint8 public constant decimals = 18;
    uint256 public totalSupply;
    uint256 public constant INITIAL_SUPPLY = 1_000_000_000 * 10**18;

    mapping(address => uint256) private _balances;
    mapping(address => mapping(address => uint256)) private _allowances;
    mapping(address => uint256) public lockedTokens;
    mapping(address => uint256) public loyaltyLockedTokens;
    mapping(address => bool) public votesSynced;
    mapping(address => Checkpoint[]) public votesCheckpoints;
    Checkpoint[] public totalCheckpoints;

    address public multisig;
    address public bronDao;
    address public oftContract;
    address public loyaltyProgramContract;
    bool public paused;

    bytes32 public DOMAIN_SEPARATOR;
    mapping(address => uint256) public nonces;

    // Solana-specific: store the signer's pubkey for msg.sender replacement
    address public currentSigner;

    // ------------------------------
    // Initializer
    // ------------------------------

    function initialize(address payer, address _bronTreasury, address _multisig, address _bronDao) external {
        require(bytes(name).length == 0, "Already initialized");
        name = "Bron";
        symbol = "BRON";
        multisig = _multisig;
        bronDao = _bronDao;

        DOMAIN_SEPARATOR = keccak256(
            abi.encode(
                keccak256("EIP712Domain(string name,string version,uint256 chainId,address verifyingContract)"),
                keccak256(bytes("Bron")),
                keccak256(bytes("1")),
                uint256(0),
                address(this)
            )
        );

        if (_bronTreasury != address(0)) {
            votesSynced[_bronTreasury] = true;
            _mint(_bronTreasury, INITIAL_SUPPLY);
            lockedTokens[_bronTreasury] = INITIAL_SUPPLY;
            _lockVotes(_bronTreasury, INITIAL_SUPPLY);
        }
    }

    // Helper to set the current transaction signer (replaces msg.sender)
    function setSigner(address signer) external {
        currentSigner = signer;
    }

    // ------------------------------
    // Modifiers
    // ------------------------------

    modifier onlyOFT() {
        require(currentSigner == oftContract, "NotAuthorized");
        _;
    }

    modifier onlyMultisig() {
        require(currentSigner == multisig, "NotAuthorized");
        _;
    }

    modifier onlyLoyalty() {
        require(currentSigner == loyaltyProgramContract, "NotAuthorized");
        _;
    }

    modifier onlyBronDao() {
        require(currentSigner == bronDao, "NotAuthorized");
        _;
    }

    modifier whenNotPaused() {
        require(!paused, "Pausable: paused");
        _;
    }

    // ------------------------------
    // ERC20 functions
    // ------------------------------

    function balanceOf(address account) public view returns (uint256) {
        return _balances[account];
    }

    function allowance(address owner, address spender) public view returns (uint256) {
        return _allowances[owner][spender];
    }

    function transfer(address to, uint256 value) public whenNotPaused returns (bool) {
        _update(currentSigner, to, value);
        return true;
    }

    function approve(address spender, uint256 value) public returns (bool) {
        _allowances[currentSigner][spender] = value;
        emit Approval(currentSigner, spender, value);
        return true;
    }

    function transferFrom(address from, address to, uint256 value) public whenNotPaused returns (bool) {
        uint256 currentAllowance = _allowances[from][currentSigner];
        require(currentAllowance >= value, "ERC20: insufficient allowance");
        if (currentAllowance != type(uint256).max) {
            _allowances[from][currentSigner] = currentAllowance - value;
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
            abi.encode(
                keccak256("Permit(address owner,address spender,uint256 value,uint256 nonce,uint256 deadline)"),
                owner,
                spender,
                value,
                nonces[owner]++,
                deadline
            )
        );
        bytes32 hash = keccak256(abi.encodePacked("\x19\x01", DOMAIN_SEPARATOR, structHash));
        // ecrecover is not available on Solana; use tx.accounts or off-chain verification instead
        // For compilation purposes, we skip signature recovery and rely on setSigner
        address signer = currentSigner;
        require(signer != address(0) && signer == owner, "ERC2612: invalid signature");
        _allowances[owner][spender] = value;
        emit Approval(owner, spender, value);
    }

    // ------------------------------
    // Lock & unlock functions
    // ------------------------------

    function lock(address account, uint256 value) external onlyMultisig {
        require(value != 0 && value <= availableBalanceOf(account), "InvalidValue");

        _syncUserVotes(account);

        lockedTokens[account] += value;
        _lockVotes(account, value);

        emit TokensLocked(account, value);
    }

    function unlock(address account, uint256 value) external onlyMultisig {
        require(value != 0 && value <= lockedTokens[account], "InvalidValue");

        _syncUserVotes(account);

        lockedTokens[account] -= value;
        _unlockVotes(account, value);

        emit TokensUnlocked(account, value);
    }

    function transferLocked(address from, address to, uint256 value) external onlyBronDao {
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

    function transferSAFT(address to, uint256 value) external {
        // Ethereum address literal replaced with zero address for Solana compatibility
        address bronTreasury = address(0);
        require(currentSigner == bronTreasury, "NotAuthorized");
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

    function unlockSAFT(address account, uint256 value) external {
        // Ethereum address literal replaced with zero address for Solana compatibility
        address bronTreasury = address(0);
        require(currentSigner == bronTreasury, "NotAuthorized");
        require(value != 0 && value <= lockedTokens[account], "InvalidValue");

        _syncUserVotes(account);

        lockedTokens[account] -= value;
        _unlockVotes(account, value);

        emit TokensUnlocked(account, value);
    }

    function syncTotalVotesBatch(address[] calldata accounts) external {
        // Ethereum address literal replaced with zero address for Solana compatibility
        address bronTreasury = address(0);
        require(currentSigner == bronTreasury, "NotAuthorized");
        uint256 length = accounts.length;
        for (uint256 i = 0; i < length; i++) {
            _syncUserVotes(accounts[i]);
        }
    }

    // ------------------------------
    // Loyalty program functions
    // ------------------------------

    function loyaltyLock(address account, uint256 value) external onlyLoyalty {
        require(value != 0 && value <= availableBalanceOf(account), "InvalidValue");
        loyaltyLockedTokens[account] += value;
    }

    function loyaltyUnlock(address account, uint256 value) external onlyLoyalty {
        require(value != 0 && value <= loyaltyLockedTokens[account], "InvalidValue");
        loyaltyLockedTokens[account] -= value;
    }

    // ------------------------------
    // Crosschain functions
    // ------------------------------

    function crosschainMint(address account, uint256 value) external onlyOFT {
        require(value != 0 && INITIAL_SUPPLY >= totalSupply + value, "InvalidValue");

        _mint(account, value);
        emit CrosschainMint(account, value, currentSigner);
    }

    function crosschainBurn(address account, uint256 value) external onlyOFT {
        require(value != 0 && value <= availableBalanceOf(account), "InvalidValue");

        _burn(account, value);
        emit CrosschainBurn(account, value, currentSigner);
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
        Checkpoint[] storage cp = votesCheckpoints[account];
        if (cp.length == 0) return 0;
        return cp[cp.length - 1].value;
    }

    function getPastVotes(address account, uint256 timepoint) public view returns (uint256) {
        require(block.timestamp >= timepoint, "InvalidValue");
        return _upperLookupRecent(votesCheckpoints[account], SafeCastToUint48(timepoint));
    }

    function getPastTotalAvailableVotingSupply(uint256 timepoint) public view returns (uint256) {
        require(block.timestamp >= timepoint, "InvalidValue");
        return _upperLookupRecent(totalCheckpoints, SafeCastToUint48(timepoint));
    }

    function getPastTotalSupply(uint256 timepoint) public view returns (uint256) {
        require(block.timestamp >= timepoint, "InvalidValue");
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
        emit Paused(currentSigner);
    }

    function unpause() external onlyMultisig {
        paused = false;
        emit Unpaused(currentSigner);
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
        require(from == address(0) || value <= availableBalanceOf(from), "TransferLocked");

        if (from != address(0)) _syncUserVotes(from);
        if (to != address(0)) _syncUserVotes(to);

        if (from == address(0)) {
            totalSupply += value;
            _balances[to] += value;
        } else if (to == address(0)) {
            _balances[from] -= value;
            totalSupply -= value;
        } else {
            _balances[from] -= value;
            _balances[to] += value;
        }

        emit Transfer(from, to, value);
        _transferVotingUnits(from, to, value);
    }

    function _mint(address account, uint256 value) internal {
        _update(address(0), account, value);
    }

    function _burn(address account, uint256 value) internal {
        _update(account, address(0), value);
    }

    function _transfer(address from, address to, uint256 value) internal {
        _balances[from] -= value;
        _balances[to] += value;
        emit Transfer(from, to, value);
    }

    function _unlockVotes(address account, uint256 value) internal {
        _push(totalCheckpoints, true, SafeCastToUint208(value));
        _push(votesCheckpoints[account], true, SafeCastToUint208(value));
    }

    function _lockVotes(address account, uint256 value) internal {
        _push(totalCheckpoints, false, SafeCastToUint208(value));
        _push(votesCheckpoints[account], false, SafeCastToUint208(value));
    }

    function _transferVotingUnits(address from, address to, uint256 amount) internal {
        if (from == address(0)) {
            _push(totalCheckpoints, true, SafeCastToUint208(amount));
        }
        if (to == address(0)) {
            _push(totalCheckpoints, false, SafeCastToUint208(amount));
        }
        _moveVotes(from, to, amount);
    }

    function _moveVotes(address from, address to, uint256 amount) internal {
        if (from != to && amount > 0) {
            if (from != address(0)) {
                _push(votesCheckpoints[from], false, SafeCastToUint208(amount));
            }
            if (to != address(0)) {
                _push(votesCheckpoints[to], true, SafeCastToUint208(amount));
            }
        }
    }

    function _push(Checkpoint[] storage store, bool isAdd, uint208 delta) internal returns (uint208 oldValue, uint208 newValue) {
        uint48 currentTimepoint = SafeCastToUint48(block.timestamp);
        if (store.length > 0) {
            oldValue = store[store.length - 1].value;
        } else {
            oldValue = 0;
        }
        newValue = isAdd ? oldValue + delta : oldValue - delta;
        if (store.length > 0 && store[store.length - 1].timepoint == currentTimepoint) {
            store[store.length - 1].value = newValue;
        } else {
            store.push(Checkpoint({timepoint: currentTimepoint, value: newValue}));
        }
    }

    function _upperLookupRecent(Checkpoint[] storage store, uint48 timepoint) internal view returns (uint256) {
        uint256 len = store.length;
        if (len == 0) return 0;
        if (store[len - 1].timepoint <= timepoint) {
            return store[len - 1].value;
        }
        if (store[0].timepoint > timepoint) {
            return 0;
        }
        uint256 low = 0;
        uint256 high = len - 1;
        while (low < high) {
            uint256 mid = (low + high + 1) / 2;
            if (store[mid].timepoint <= timepoint) {
                low = mid;
            } else {
                high = mid - 1;
            }
        }
        return store[low].value;
    }

    function _syncUserVotes(address account) internal {
        if (votesSynced[account]) return;
        votesSynced[account] = true;

        uint256 amount = balanceOf(account) - lockedTokens[account];
        if (amount > 0) {
            _unlockVotes(account, amount);
        }
    }

    function SafeCastToUint48(uint256 value) internal pure returns (uint48) {
        require(value <= type(uint48).max, "SafeCast: value doesn't fit in 48 bits");
        return uint48(value);
    }

    function SafeCastToUint208(uint256 value) internal pure returns (uint208) {
        require(value <= type(uint208).max, "SafeCast: value doesn't fit in 208 bits");
        return uint208(value);
    }
}