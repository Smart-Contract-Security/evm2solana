// SPDX-License-Identifier: Apache-2.0.
pragma solidity ^0.8.16;

import "solana";

string constant NAME = "Bombie";
string constant SYMBOL = "BOMB";

contract BOMBToken {
    bytes32 public constant MINTER_ROLE = keccak256("MINTER_ROLE");
    bytes32 public constant BURNER_ROLE = keccak256("BURNER_ROLE");
    
    address private _admin;
    uint256 private _totalSupply;
    mapping(address => uint256) private _balances;
    mapping(address => mapping(address => uint256)) private _allowances;
    mapping(address => uint256) private _nonces;
    mapping(address => uint256) private _delegates;
    mapping(address => uint256) private _checkpoints;
    mapping(address => mapping(uint256 => uint256)) private _checkpointValues;
    mapping(address => uint256) private _numCheckpoints;
    mapping(address => mapping(address => bool)) private _roles;
    
    uint256 private constant _maxSupply = 10_000_000_000 * 1e18;
    uint256 private constant _defaultAdminTransferDelay = 3 days;
    
    event Transfer(address indexed from, address indexed to, uint256 value);
    event Approval(address indexed owner, address indexed spender, uint256 value);
    event RoleGranted(bytes32 indexed role, address indexed account, address indexed sender);
    event RoleRevoked(bytes32 indexed role, address indexed account, address indexed sender);
    event DelegateChanged(address indexed delegator, address indexed fromDelegate, address indexed toDelegate);
    event DelegateVotesChanged(address indexed delegate, uint256 previousBalance, uint256 newBalance);

    constructor() {
        _admin = tx.accounts.dataAccount.key;
        _grantRole(MINTER_ROLE, _admin);
        _grantRole(BURNER_ROLE, _admin);
    }

    modifier onlyRole(bytes32 role) {
        require(_hasRole(role, tx.accounts.dataAccount.key), "AccessControl: sender missing role");
        _;
    }

    function name() public pure returns (string memory) {
        return NAME;
    }

    function symbol() public pure returns (string memory) {
        return SYMBOL;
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

    function transfer(address to, uint256 amount) public returns (bool) {
        address owner = tx.accounts.dataAccount.key;
        _transfer(owner, to, amount);
        return true;
    }

    function allowance(address owner, address spender) public view returns (uint256) {
        return _allowances[owner][spender];
    }

    function approve(address spender, uint256 amount) public returns (bool) {
        address owner = tx.accounts.dataAccount.key;
        _approve(owner, spender, amount);
        return true;
    }

    function transferFrom(address from, address to, uint256 amount) public returns (bool) {
        address spender = tx.accounts.dataAccount.key;
        _spendAllowance(from, spender, amount);
        _transfer(from, to, amount);
        return true;
    }

    function increaseAllowance(address spender, uint256 addedValue) public returns (bool) {
        address owner = tx.accounts.dataAccount.key;
        _approve(owner, spender, allowance(owner, spender) + addedValue);
        return true;
    }

    function decreaseAllowance(address spender, uint256 subtractedValue) public returns (bool) {
        address owner = tx.accounts.dataAccount.key;
        uint256 currentAllowance = allowance(owner, spender);
        require(currentAllowance >= subtractedValue, "ERC20: decreased allowance below zero");
        unchecked {
            _approve(owner, spender, currentAllowance - subtractedValue);
        }
        return true;
    }

    function mint(address to, uint256 amount) public onlyRole(MINTER_ROLE) {
        _mint(to, amount);
    }

    function burn(uint256 amount) public onlyRole(BURNER_ROLE) {
        _burn(tx.accounts.dataAccount.key, amount);
    }

    function burnFrom(address account, uint256 amount) public {
        _spendAllowance(account, tx.accounts.dataAccount.key, amount);
        _burn(account, amount);
    }

    function nonces(address owner) public view returns (uint256) {
        return _nonces[owner];
    }

    function DOMAIN_SEPARATOR() public view returns (bytes32) {
        return keccak256(abi.encode(
            keccak256("EIP712Domain(string name,string version,uint256 chainId,address verifyingContract)"),
            keccak256(bytes(NAME)),
            keccak256(bytes("1")),
            block.chainid,
            address(this)
        ));
    }

    function permit(address owner, address spender, uint256 value, uint256 deadline, uint8 v, bytes32 r, bytes32 s) public {
        require(block.timestamp <= deadline, "ERC20Permit: expired deadline");
        bytes32 structHash = keccak256(abi.encode(
            keccak256("Permit(address owner,address spender,uint256 value,uint256 nonce,uint256 deadline)"),
            owner,
            spender,
            value,
            _useNonce(owner),
            deadline
        ));
        bytes32 hash = keccak256(abi.encodePacked("\x19\x01", DOMAIN_SEPARATOR(), structHash));
        address signer = ecrecover(hash, v, r, s);
        require(signer == owner, "ERC20Permit: invalid signature");
        _approve(owner, spender, value);
    }

    function delegate(address delegatee) public {
        _delegate(tx.accounts.dataAccount.key, delegatee);
    }

    function delegateBySig(address delegatee, uint256 nonce, uint256 expiry, uint8 v, bytes32 r, bytes32 s) public {
        require(block.timestamp <= expiry, "ERC20Votes: signature expired");
        bytes32 structHash = keccak256(abi.encode(
            keccak256("Delegation(address delegatee,uint256 nonce,uint256 expiry)"),
            delegatee,
            nonce,
            expiry
        ));
        bytes32 hash = keccak256(abi.encodePacked("\x19\x01", DOMAIN_SEPARATOR(), structHash));
        address signer = ecrecover(hash, v, r, s);
        require(nonce == _useNonce(signer), "ERC20Votes: invalid nonce");
        _delegate(signer, delegatee);
    }

    function getVotes(address account) public view returns (uint256) {
        uint256 pos = _numCheckpoints[account];
        if (pos == 0) {
            return 0;
        }
        return _checkpointValues[account][pos - 1];
    }

    function getPastVotes(address account, uint256 timepoint) public view returns (uint256) {
        require(timepoint < block.number, "ERC20Votes: future lookup");
        return _checkpointsLookup(account, timepoint);
    }

    function getPastTotalSupply(uint256 timepoint) public view returns (uint256) {
        require(timepoint < block.number, "ERC20Votes: future lookup");
        return _checkpointsLookup(address(0), timepoint);
    }

    function getAdmin() public view returns (address) {
        return _admin;
    }

    function hasRole(bytes32 role, address account) public view returns (bool) {
        return _hasRole(role, account);
    }

    function grantRole(bytes32 role, address account) public onlyRole(0x00) {
        _grantRole(role, account);
    }

    function revokeRole(bytes32 role, address account) public onlyRole(0x00) {
        _revokeRole(role, account);
    }

    function renounceRole(bytes32 role, address account) public {
        require(account == tx.accounts.dataAccount.key, "AccessControl: can only renounce roles for self");
        _revokeRole(role, account);
    }

    function _transfer(address from, address to, uint256 amount) internal {
        require(from != address(0), "ERC20: transfer from the zero address");
        require(to != address(0), "ERC20: transfer to the zero address");
        uint256 fromBalance = _balances[from];
        require(fromBalance >= amount, "ERC20: transfer amount exceeds balance");
        unchecked {
            _balances[from] = fromBalance - amount;
            _balances[to] += amount;
        }
        emit Transfer(from, to, amount);
        _moveDelegates(from, to, amount);
    }

    function _mint(address account, uint256 amount) internal {
        require(account != address(0), "ERC20: mint to the zero address");
        require(_totalSupply + amount <= _maxSupply, "ERC20Votes: max supply exceeded");
        _totalSupply += amount;
        unchecked {
            _balances[account] += amount;
        }
        emit Transfer(address(0), account, amount);
        _moveDelegates(address(0), account, amount);
    }

    function _burn(address account, uint256 amount) internal {
        require(account != address(0), "ERC20: burn from the zero address");
        uint256 accountBalance = _balances[account];
        require(accountBalance >= amount, "ERC20: burn amount exceeds balance");
        unchecked {
            _balances[account] = accountBalance - amount;
            _totalSupply -= amount;
        }
        emit Transfer(account, address(0), amount);
        _moveDelegates(account, address(0), amount);
    }

    function _approve(address owner, address spender, uint256 amount) internal {
        require(owner != address(0), "ERC20: approve from the zero address");
        require(spender != address(0), "ERC20: approve to the zero address");
        _allowances[owner][spender] = amount;
        emit Approval(owner, spender, amount);
    }

    function _spendAllowance(address owner, address spender, uint256 amount) internal {
        uint256 currentAllowance = allowance(owner, spender);
        if (currentAllowance != type(uint256).max) {
            require(currentAllowance >= amount, "ERC20: insufficient allowance");
            unchecked {
                _approve(owner, spender, currentAllowance - amount);
            }
        }
    }

    function _useNonce(address owner) internal returns (uint256 current) {
        current = _nonces[owner];
        _nonces[owner] = current + 1;
    }

    function _hasRole(bytes32 role, address account) internal view returns (bool) {
        return _roles[account][role];
    }

    function _grantRole(bytes32 role, address account) internal {
        if (!_hasRole(role, account)) {
            _roles[account][role] = true;
            emit RoleGranted(role, account, tx.accounts.dataAccount.key);
        }
    }

    function _revokeRole(bytes32 role, address account) internal {
        if (_hasRole(role, account)) {
            _roles[account][role] = false;
            emit RoleRevoked(role, account, tx.accounts.dataAccount.key);
        }
    }

    function _delegate(address delegator, address delegatee) internal {
        address currentDelegate = address(uint160(_delegates[delegator]));
        _delegates[delegator] = uint256(uint160(delegatee));
        emit DelegateChanged(delegator, currentDelegate, delegatee);
        _moveDelegates(currentDelegate, delegatee, _balances[delegator]);
    }

    function _moveDelegates(address from, address to, uint256 amount) internal {
        if (from != to && amount > 0) {
            if (from != address(0)) {
                _writeCheckpoint(from, _subtract, amount);
            }
            if (to != address(0)) {
                _writeCheckpoint(to, _add, amount);
            }
        }
    }

    function _writeCheckpoint(address delegatee, function(uint256, uint256) pure returns (uint256) op, uint256 delta) internal {
        uint256 pos = _numCheckpoints[delegatee];
        uint256 oldWeight = pos == 0 ? 0 : _checkpointValues[delegatee][pos - 1];
        uint256 newWeight = op(oldWeight, delta);
        _checkpointValues[delegatee][pos] = newWeight;
        _checkpoints[delegatee] = block.number;
        _numCheckpoints[delegatee] = pos + 1;
        emit DelegateVotesChanged(delegatee, oldWeight, newWeight);
    }

    function _checkpointsLookup(address account, uint256 timepoint) internal view returns (uint256) {
        uint256 pos = _numCheckpoints[account];
        if (pos == 0) {
            return 0;
        }
        uint256 low = 0;
        uint256 high = pos - 1;
        while (low < high) {
            uint256 mid = (low + high) / 2;
            if (_checkpoints[account] <= timepoint) {
                low = mid + 1;
            } else {
                high = mid;
            }
        }
        return _checkpointValues[account][low];
    }

    function _add(uint256 a, uint256 b) internal pure returns (uint256) {
        return a + b;
    }

    function _subtract(uint256 a, uint256 b) internal pure returns (uint256) {
        return a - b;
    }
}