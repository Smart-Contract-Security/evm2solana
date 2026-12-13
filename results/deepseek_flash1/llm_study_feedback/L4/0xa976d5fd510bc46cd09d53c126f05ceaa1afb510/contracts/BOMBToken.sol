// SPDX-License-Identifier: Apache-2.0.
pragma solidity ^0.8.16;

import "solana";

string constant NAME = "Bombie";
string constant SYMBOL = "BOMB";

contract BOMBToken {
    bytes32 public constant MINTER_ROLE = keccak256("MINTER_ROLE");
    bytes32 public constant BURNER_ROLE = keccak256("BURNER_ROLE");
    uint256 public constant MAX_SUPPLY = 10_000_000_000 * 1e18;
    bytes32 public constant DEFAULT_ADMIN_ROLE = 0x00;

    mapping(address => uint256) private _balances;
    mapping(address => mapping(address => uint256)) private _allowances;
    uint256 private _totalSupply;
    mapping(bytes32 => mapping(address => bool)) private _roles;

    event Transfer(address indexed from, address indexed to, uint256 value);
    event Approval(address indexed owner, address indexed spender, uint256 value);
    event RoleGranted(bytes32 indexed role, address indexed account, address indexed sender);
    event RoleRevoked(bytes32 indexed role, address indexed account, address indexed sender);

    constructor() {
        _grantRole(DEFAULT_ADMIN_ROLE, tx.sender);
        _grantRole(MINTER_ROLE, tx.sender);
        _grantRole(BURNER_ROLE, tx.sender);
    }

    modifier onlyRole(bytes32 role) {
        require(hasRole(role, tx.sender), "BOMB: missing role");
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
        _transfer(tx.sender, to, amount);
        return true;
    }

    function allowance(address owner, address spender) public view returns (uint256) {
        return _allowances[owner][spender];
    }

    function approve(address spender, uint256 amount) public returns (bool) {
        _approve(tx.sender, spender, amount);
        return true;
    }

    function transferFrom(address from, address to, uint256 amount) public returns (bool) {
        uint256 currentAllowance = _allowances[from][tx.sender];
        require(currentAllowance >= amount, "BOMB: insufficient allowance");
        _approve(from, tx.sender, currentAllowance - amount);
        _transfer(from, to, amount);
        return true;
    }

    function mint(address to, uint256 amount) public onlyRole(MINTER_ROLE) {
        require(_totalSupply + amount <= MAX_SUPPLY, "BOMB: max supply exceeded");
        _mint(to, amount);
    }

    function burn(uint256 amount) public onlyRole(BURNER_ROLE) {
        _burn(tx.sender, amount);
    }

    function hasRole(bytes32 role, address account) public view returns (bool) {
        return _roles[role][account];
    }

    function grantRole(bytes32 role, address account) public onlyRole(DEFAULT_ADMIN_ROLE) {
        _grantRole(role, account);
    }

    function revokeRole(bytes32 role, address account) public onlyRole(DEFAULT_ADMIN_ROLE) {
        _revokeRole(role, account);
    }

    function _transfer(address from, address to, uint256 amount) internal {
        require(from != address(0), "BOMB: transfer from zero address");
        require(to != address(0), "BOMB: transfer to zero address");
        require(_balances[from] >= amount, "BOMB: insufficient balance");
        _balances[from] -= amount;
        _balances[to] += amount;
        emit Transfer(from, to, amount);
    }

    function _mint(address account, uint256 amount) internal {
        require(account != address(0), "BOMB: mint to zero address");
        _totalSupply += amount;
        _balances[account] += amount;
        emit Transfer(address(0), account, amount);
    }

    function _burn(address account, uint256 amount) internal {
        require(account != address(0), "BOMB: burn from zero address");
        require(_balances[account] >= amount, "BOMB: burn amount exceeds balance");
        _balances[account] -= amount;
        _totalSupply -= amount;
        emit Transfer(account, address(0), amount);
    }

    function _approve(address owner, address spender, uint256 amount) internal {
        require(owner != address(0), "BOMB: approve from zero address");
        require(spender != address(0), "BOMB: approve to zero address");
        _allowances[owner][spender] = amount;
        emit Approval(owner, spender, amount);
    }

    function _grantRole(bytes32 role, address account) internal {
        require(!hasRole(role, account), "BOMB: role already granted");
        _roles[role][account] = true;
        emit RoleGranted(role, account, tx.sender);
    }

    function _revokeRole(bytes32 role, address account) internal {
        require(hasRole(role, account), "BOMB: role not granted");
        _roles[role][account] = false;
        emit RoleRevoked(role, account, tx.sender);
    }
}