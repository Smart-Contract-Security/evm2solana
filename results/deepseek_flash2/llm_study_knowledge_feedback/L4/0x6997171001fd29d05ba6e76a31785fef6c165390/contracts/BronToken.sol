// SPDX-License-Identifier: MIT

import "solana";
import {Checkpoints} from "@openzeppelin/contracts/utils/structs/Checkpoints.sol";
import {SafeCast} from "@openzeppelin/contracts/utils/math/SafeCast.sol";

contract BronToken {
    using Checkpoints for Checkpoints.Trace208;

    // ------------------------------
    // Storage
    // ------------------------------

    address public multisig;
    address public bronDao;
    address public oftContract;
    address public loyaltyProgramContract;

    uint256 public constant TOTAL_SUPPLY = 100_000_000 * 10**18;

    mapping(address => uint256) public lockedTokens;
    mapping(address => uint256) public loyaltyLockedTokens;
    mapping(address => bool) public votesSynced;
    mapping(address => Checkpoints.Trace208) public votesCheckpoints;
    Checkpoints.Trace208 public totalCheckpoints;

    mapping(address => uint256) private _balances;
    uint256 private _totalSupply;
    string private _name;
    string private _symbol;
    bool private _paused;

    // ------------------------------
    // Events
    // ------------------------------

    event TokensLocked(address indexed account, uint256 value);
    event TokensUnlocked(address indexed account, uint256 value);
    event LockedTransferred(address indexed from, address indexed to, uint256 value);
    event CrosschainMint(address indexed account, uint256 value, address sender);
    event CrosschainBurn(address indexed account, uint256 value, address sender);
    event Transfer(address indexed from, address indexed to, uint256 value);
    event Paused(address account);
    event Unpaused(address account);

    // ------------------------------
    // Initializer
    // ------------------------------

    function initialize(address _bronTreasury, address _multisig, address _bronDao) external {
        _name = "Bron";
        _symbol = "BRON";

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
        require(tx.accounts.sender.key == oftContract, "not OFT");
        _;
    }

    modifier onlyMultisig() {
        require(tx.accounts.sender.key == multisig, "not multisig");
        _;
    }

    modifier onlyLoyalty() {
        require(tx.accounts.sender.key == loyaltyProgramContract, "not loyalty");
        _;
    }

    modifier onlyBronDao() {
        require(tx.accounts.sender.key == bronDao, "not bronDao");
        _;
    }

    modifier whenNotPaused() {
        require(!_paused, "paused");
        _;
    }

    // ------------------------------
    // Lock & unlock functions
    // ------------------------------

    function lock(address account, uint256 value) external onlyMultisig {
        require(value != 0 && value <= availableBalanceOf(account), "invalid lock");

        _syncUserVotes(account);

        lockedTokens[account] += value;
        _lockVotes(account, value);

        emit TokensLocked(account, value);
    }

    function unlock(address account, uint256 value) external onlyMultisig {
        require(value != 0 && value <= lockedTokens[account], "invalid unlock");

        _syncUserVotes(account);

        lockedTokens[account] -= value;
        _unlockVotes(account, value);

        emit TokensUnlocked(account, value);
    }

    function transferLocked(address from, address to, uint256 value) external onlyBronDao {
        require(value != 0 && value <= lockedTokens[from], "invalid transfer");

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
        address bronTreasury = address(0);
        require(tx.accounts.sender.key == bronTreasury, "not treasury");
        require(value != 0 && value <= lockedTokens[bronTreasury], "invalid transfer");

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
        address bronTreasury = address(0);
        require(tx.accounts.sender.key == bronTreasury, "not treasury");
        require(value != 0 && value <= lockedTokens[account], "invalid unlock");

        _syncUserVotes(account);

        lockedTokens[account] -= value;
        _unlockVotes(account, value);

        emit TokensUnlocked(account, value);
    }

    function syncTotalVotesBatch(address[] calldata accounts) external {
        address bronTreasury = address(0);
        require(tx.accounts.sender.key == bronTreasury, "not treasury");
        uint256 length = accounts.length;
        for (uint256 i = 0; i < length; i++) {
            _syncUserVotes(accounts[i]);
        }
    }

    // ------------------------------
    // Loyalty program functions
    // ------------------------------

    function loyaltyLock(address account, uint256 value) external onlyLoyalty {
        require(value != 0 && value <= availableBalanceOf(account), "invalid lock");
        loyaltyLockedTokens[account] += value;
    }

    function loyaltyUnlock(address account, uint256 value) external onlyLoyalty {
        require(value != 0 && value <= loyaltyLockedTokens[account], "invalid unlock");
        loyaltyLockedTokens[account] -= value;
    }

    // ------------------------------
    // Crosschain functions
    // ------------------------------

    function crosschainMint(address account, uint256 value) external onlyOFT {
        require(value != 0 && TOTAL_SUPPLY >= totalSupply() + value, "supply exceeded");

        _mint(account, value);
        emit CrosschainMint(account, value, tx.accounts.sender.key);
    }

    function crosschainBurn(address account, uint256 value) external onlyOFT {
        require(value != 0 && value <= availableBalanceOf(account), "invalid burn");

        _burn(account, value);
        emit CrosschainBurn(account, value, tx.accounts.sender.key);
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
        return votesCheckpoints[account].latest();
    }

    function getPastVotes(address account, uint256 timepoint) public view returns (uint256) {
        require(block.timestamp >= timepoint, "future timepoint");
        return votesCheckpoints[account].upperLookupRecent(SafeCast.toUint48(timepoint));
    }

    function getPastTotalAvailableVotingSupply(uint256 timepoint) public view returns (uint256) {
        require(block.timestamp >= timepoint, "future timepoint");
        return totalCheckpoints.upperLookupRecent(SafeCast.toUint48(timepoint));
    }

    function getPastTotalSupply(uint256 timepoint) public view returns (uint256) {
        require(block.timestamp >= timepoint, "future timepoint");
        return totalCheckpoints.upperLookupRecent(SafeCast.toUint48(timepoint));
    }

    function clock() public view returns (uint48) {
        return uint48(block.timestamp);
    }

    function CLOCK_MODE() public pure returns (string memory) {
        return "mode=timestamp";
    }

    // ------------------------------
    // ERC20 functions
    // ------------------------------

    function name() public view returns (string memory) {
        return _name;
    }

    function symbol() public view returns (string memory) {
        return _symbol;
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

    function transfer(address to, uint256 value) public returns (bool) {
        _transfer(tx.accounts.sender.key, to, value);
        return true;
    }

    function approve(address spender, uint256 value) public returns (bool) {
        _allowances[tx.accounts.sender.key][spender] = value;
        emit Approval(tx.accounts.sender.key, spender, value);
        return true;
    }

    function transferFrom(address from, address to, uint256 value) public returns (bool) {
        uint256 currentAllowance = _allowances[from][tx.accounts.sender.key];
        require(currentAllowance >= value, "allowance exceeded");
        _allowances[from][tx.accounts.sender.key] = currentAllowance - value;
        _transfer(from, to, value);
        return true;
    }

    function allowance(address owner, address spender) public view returns (uint256) {
        return _allowances[owner][spender];
    }

    mapping(address => mapping(address => uint256)) private _allowances;

    event Approval(address indexed owner, address indexed spender, uint256 value);

    // ------------------------------
    // Admin functions
    // ------------------------------

    function pause() external onlyMultisig {
        _paused = true;
        emit Paused(tx.accounts.sender.key);
    }

    function unpause() external onlyMultisig {
        _paused = false;
        emit Unpaused(tx.accounts.sender.key);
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

    function updateLoyaltyProgramContract(address _loyaltyProgramContract) external onlyBronDao {
        loyaltyProgramContract = _loyaltyProgramContract;
    }

    // ------------------------------
    // Internal functions
    // ------------------------------

    function _update(address from, address to, uint256 value) internal whenNotPaused() {
        require(from == address(0) || value <= availableBalanceOf(from), "insufficient balance");

        if (from != address(0)) _syncUserVotes(from);
        if (to != address(0)) _syncUserVotes(to);

        if (from == address(0)) {
            _totalSupply += value;
        } else {
            require(_balances[from] >= value, "insufficient balance");
            _balances[from] -= value;
        }

        if (to == address(0)) {
            _totalSupply -= value;
        } else {
            _balances[to] += value;
        }

        emit Transfer(from, to, value);
        _transferVotingUnits(from, to, value);
    }

    function _mint(address account, uint256 value) internal {
        require(account != address(0), "zero address");
        _update(address(0), account, value);
    }

    function _burn(address account, uint256 value) internal {
        require(account != address(0), "zero address");
        _update(account, address(0), value);
    }

    function _transfer(address from, address to, uint256 value) internal {
        require(from != address(0), "zero address");
        require(to != address(0), "zero address");
        _update(from, to, value);
    }

    function _unlockVotes(address account, uint256 value) internal {
        _push(totalCheckpoints, _add, SafeCast.toUint208(value));
        _push(
            votesCheckpoints[account],
            _add,
            SafeCast.toUint208(value)
        );
    }

    function _lockVotes(address account, uint256 value) internal {
        _push(totalCheckpoints, _subtract, SafeCast.toUint208(value));
        _push(
            votesCheckpoints[account],
            _subtract,
            SafeCast.toUint208(value)
        );
    }

    function _transferVotingUnits(address from, address to, uint256 amount) internal {
        if (from == address(0)) {
            _push(totalCheckpoints, _add, SafeCast.toUint208(amount));
        }
        if (to == address(0)) {
            _push(totalCheckpoints, _subtract, SafeCast.toUint208(amount));
        }
        _moveVotes(from, to, amount);
    }

    function _moveVotes(address from, address to, uint256 amount) internal {
        if (from != to && amount > 0) {
            if (from != address(0)) {
                _push(
                    votesCheckpoints[from],
                    _subtract,
                    SafeCast.toUint208(amount)
                );
            }
            if (to != address(0)) {
                _push(
                    votesCheckpoints[to],
                    _add,
                    SafeCast.toUint208(amount)
                );
            }
        }
    }

    function _push(
        Checkpoints.Trace208 storage store,
        function(uint208, uint208) view returns (uint208) op,
        uint208 delta
    ) private returns (uint208 oldValue, uint208 newValue) {
        return store.push(SafeCast.toUint48(block.timestamp), op(store.latest(), delta));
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

}