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
    mapping(address => uint256) private _votingPower;
    mapping(address => mapping(uint256 => uint256)) private _checkpoints;
    mapping(address => uint256) private _numCheckpoints;
    mapping(address => bool) private _hasRole;
    mapping(bytes32 => mapping(address => bool)) private _roles;
    
    uint256 private constant _maxSupply = 10_000_000_000 * 1e18;
    uint256 private constant _defaultAdminTransferDelay = 3 days;
    uint256 private _adminTransferDelay;
    uint256 private _pendingAdminChangeTime;
    address private _pendingAdmin;
    
    event Transfer(address indexed from, address indexed to, uint256 value);
    event Approval(address indexed owner, address indexed spender, uint256 value);
    event RoleGranted(bytes32 indexed role, address indexed account, address indexed sender);
    event RoleRevoked(bytes32 indexed role, address indexed account, address indexed sender);
    event DelegateChanged(address indexed delegator, address indexed fromDelegate, address indexed toDelegate);
    event DelegateVotesChanged(address indexed delegate, uint256 previousBalance, uint256 newBalance);

    constructor() {
        _admin = tx.accounts.dataAccount.key;
        _adminTransferDelay = _defaultAdminTransferDelay;
        _roles[MINTER_ROLE][_admin] = true;
        _roles[BURNER_ROLE][_admin] = true;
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

    function mint(address to, uint256 amount) public {
        require(hasRole(MINTER_ROLE, tx.accounts.dataAccount.key), "BOMBToken: must have minter role to mint");
        _mint(to, amount);
    }

    function burn(uint256 amount) public {
        require(hasRole(BURNER_ROLE, tx.accounts.dataAccount.key), "BOMBToken: must have burner role to burn");
        _burn(tx.accounts.dataAccount.key, amount);
    }

    function burnFrom(address account, uint256 amount) public {
        _spendAllowance(account, tx.accounts.dataAccount.key, amount);
        _burn(account, amount);
    }

    function getVotes(address account) public view returns (uint256) {
        return _votingPower[account];
    }

    function getPastVotes(address account, uint256 timepoint) public view returns (uint256) {
        require(timepoint < block.number, "ERC20Votes: future lookup");
        return _checkpoints[account][timepoint];
    }

    function delegates(address account) public view returns (address) {
        return account;
    }

    function delegate(address delegatee) public {
        _delegate(tx.accounts.dataAccount.key, delegatee);
    }

    function delegateBySig(address delegatee, uint256 nonce, uint256 expiry, uint8 v, bytes32 r, bytes32 s) public {
        require(block.timestamp <= expiry, "ERC20Votes: signature expired");
        address signer = ecrecover(keccak256(abi.encodePacked(delegatee, nonce, expiry)), v, r, s);
        require(nonce == _useNonce(signer), "ERC20Votes: invalid nonce");
        _delegate(signer, delegatee);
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

    function hasRole(bytes32 role, address account) public view returns (bool) {
        return _roles[role][account];
    }

    function grantRole(bytes32 role, address account) public {
        require(hasRole(DEFAULT_ADMIN_ROLE(), tx.accounts.dataAccount.key), "AccessControl: sender must be admin");
        _grantRole(role, account);
    }

    function revokeRole(bytes32 role, address account) public {
        require(hasRole(DEFAULT_ADMIN_ROLE(), tx.accounts.dataAccount.key), "AccessControl: sender must be admin");
        _revokeRole(role, account);
    }

    function renounceRole(bytes32 role, address account) public {
        require(account == tx.accounts.dataAccount.key, "AccessControl: can only renounce roles for self");
        _revokeRole(role, account);
    }

    function DEFAULT_ADMIN_ROLE() public pure returns (bytes32) {
        return 0x00;
    }

    function owner() public view returns (address) {
        return _admin;
    }

    function pendingOwner() public view returns (address) {
        return _pendingAdmin;
    }

    function acceptOwnership() public {
        require(tx.accounts.dataAccount.key == _pendingAdmin, "AccessControl: pending admin only");
        _admin = _pendingAdmin;
        _pendingAdmin = address(0);
    }

    function grantRoleWithDelay(bytes32 role, address account, uint256 delay) public {
        require(hasRole(DEFAULT_ADMIN_ROLE(), tx.accounts.dataAccount.key), "AccessControl: sender must be admin");
        _grantRole(role, account);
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
        _moveVotingPower(from, to, amount);
    }

    function _mint(address account, uint256 amount) internal {
        require(account != address(0), "ERC20: mint to the zero address");
        require(_totalSupply + amount <= _maxSupply, "ERC20Votes: total supply exceeds max supply");

        _totalSupply += amount;
        unchecked {
            _balances[account] += amount;
        }
        emit Transfer(address(0), account, amount);
        _moveVotingPower(address(0), account, amount);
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
        _moveVotingPower(account, address(0), amount);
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

    function _delegate(address delegator, address delegatee) internal {
        _moveVotingPower(delegator, delegatee, _balances[delegator]);
        emit DelegateChanged(delegator, delegator, delegatee);
    }

    function _moveVotingPower(address src, address dst, uint256 amount) internal {
        if (src != dst && amount > 0) {
            if (src != address(0)) {
                uint256 newBalance = _votingPower[src] - amount;
                _votingPower[src] = newBalance;
                _checkpoints[src][block.number] = newBalance;
                emit DelegateVotesChanged(src, newBalance + amount, newBalance);
            }
            if (dst != address(0)) {
                uint256 newBalance = _votingPower[dst] + amount;
                _votingPower[dst] = newBalance;
                _checkpoints[dst][block.number] = newBalance;
                emit DelegateVotesChanged(dst, newBalance - amount, newBalance);
            }
        }
    }

    function _grantRole(bytes32 role, address account) internal {
        if (!hasRole(role, account)) {
            _roles[role][account] = true;
            emit RoleGranted(role, account, tx.accounts.dataAccount.key);
        }
    }

    function _revokeRole(bytes32 role, address account) internal {
        if (hasRole(role, account)) {
            _roles[role][account] = false;
            emit RoleRevoked(role, account, tx.accounts.dataAccount.key);
        }
    }
}