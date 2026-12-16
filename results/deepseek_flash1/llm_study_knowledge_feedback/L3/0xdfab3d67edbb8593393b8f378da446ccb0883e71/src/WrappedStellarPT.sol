// SPDX-License-Identifier: BUSL-1.1

import { AccountInfo } from 'solana';

/**
 * @title WrappedStellarPT
 * @notice ERC20 representation of a Stellar-native Principal Token on EVM
 * @dev Deployed by PTBridge via BeaconProxy + CREATE2 when a native Stellar PT is first bridged.
 *      Only the bridge can mint (on lock) and burn (on unlock).
 *      Uses Beacon Proxy pattern: all instances share one implementation, upgradeable in one tx.
 */
contract WrappedStellarPT {
    uint8 private _decimals;
    uint64 public maturity;
    string public stellarPtAddress;
    address public bridge;
    bool private _initialized;

    string private _name;
    string private _symbol;
    uint64 private _totalSupply;
    mapping(address => uint64) private _balances;
    mapping(address => mapping(address => uint64)) private _allowances;

    event Transfer(address indexed from, address indexed to, uint64 value);
    event Approval(address indexed owner, address indexed spender, uint64 value);

    modifier onlyBridge() {
        require(tx.accounts.bridgeAccount.key == bridge);
        _;
    }

    modifier initializer() {
        require(!_initialized);
        _;
        _initialized = true;
    }

    constructor() {
        _initialized = true;
    }

    function initialize(
        string memory name_,
        string memory symbol_,
        uint8 decimals_,
        uint64 maturity_,
        string memory stellarPtAddress_,
        address bridge_
    ) external initializer {
        _name = name_;
        _symbol = symbol_;
        _decimals = decimals_;
        maturity = maturity_;
        stellarPtAddress = stellarPtAddress_;
        bridge = bridge_;
    }

    function name() public view returns (string memory) {
        return _name;
    }

    function symbol() public view returns (string memory) {
        return _symbol;
    }

    function decimals() public view returns (uint8) {
        return _decimals;
    }

    function totalSupply() public view returns (uint64) {
        return _totalSupply;
    }

    function balanceOf(address account) public view returns (uint64) {
        return _balances[account];
    }

    function transfer(address to, uint64 amount) public returns (bool) {
        _transfer(tx.accounts.sender.key, to, amount);
        return true;
    }

    function allowance(address owner, address spender) public view returns (uint64) {
        return _allowances[owner][spender];
    }

    function approve(address spender, uint64 amount) public returns (bool) {
        _approve(tx.accounts.sender.key, spender, amount);
        return true;
    }

    function transferFrom(address from, address to, uint64 amount) public returns (bool) {
        uint64 currentAllowance = _allowances[from][tx.accounts.sender.key];
        require(currentAllowance >= amount);
        _approve(from, tx.accounts.sender.key, currentAllowance - amount);
        _transfer(from, to, amount);
        return true;
    }

    function mint(address to, uint64 amount) external onlyBridge {
        _mint(to, amount);
    }

    function burn(address from, uint64 amount) external onlyBridge {
        _burn(from, amount);
    }

    function _transfer(address from, address to, uint64 amount) internal {
        require(from != address(0));
        require(to != address(0));
        require(_balances[from] >= amount);
        _balances[from] -= amount;
        _balances[to] += amount;
        emit Transfer(from, to, amount);
    }

    function _mint(address account, uint64 amount) internal {
        require(account != address(0));
        _totalSupply += amount;
        _balances[account] += amount;
        emit Transfer(address(0), account, amount);
    }

    function _burn(address account, uint64 amount) internal {
        require(account != address(0));
        require(_balances[account] >= amount);
        _balances[account] -= amount;
        _totalSupply -= amount;
        emit Transfer(account, address(0), amount);
    }

    function _approve(address owner, address spender, uint64 amount) internal {
        require(owner != address(0));
        require(spender != address(0));
        _allowances[owner][spender] = amount;
        emit Approval(owner, spender, amount);
    }
}