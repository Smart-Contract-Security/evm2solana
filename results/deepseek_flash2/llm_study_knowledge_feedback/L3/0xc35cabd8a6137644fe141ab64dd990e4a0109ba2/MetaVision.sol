// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "solana";

contract MetaVision {
    
    // Token metadata
    string private _name = "MetaVision";
    string private _symbol = "MV";
    uint8 private _decimals = 9;
    
    // Total supply
    uint64 private _totalSupply;
    
    // Balances and allowances
    mapping(address => uint64) private _balances;
    mapping(address => mapping(address => uint64)) private _allowances;
    
    // Ownership
    address private _owner;
    
    // Trading state
    bool public tradingOpen = false;
    
    // Events
    event Transfer(address indexed from, address indexed to, uint64 value);
    event Approval(address indexed owner, address indexed spender, uint64 value);
    event OwnershipTransferred(address indexed previousOwner, address indexed newOwner);
    
    // Constructor
    constructor(address owner) {
        _owner = owner;
        _mint(owner, 1000000000 * 10 ** _decimals);
    }
    
    // Modifiers
    modifier onlyOwner() {
        require(tx.accounts.dataAccount.owner == _owner);
        _;
    }
    
    // ERC20 functions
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
    
    function transfer(address to, uint64 value) public returns (bool) {
        address owner = tx.accounts.dataAccount.owner;
        _transfer(owner, to, value);
        return true;
    }
    
    function allowance(address owner, address spender) public view returns (uint64) {
        return _allowances[owner][spender];
    }
    
    function approve(address spender, uint64 value) public returns (bool) {
        address owner = tx.accounts.dataAccount.owner;
        _approve(owner, spender, value);
        return true;
    }
    
    function transferFrom(address from, address to, uint64 value) public returns (bool) {
        address spender = tx.accounts.dataAccount.owner;
        _spendAllowance(from, spender, value);
        _transfer(from, to, value);
        return true;
    }
    
    function increaseAllowance(address spender, uint64 addedValue) public returns (bool) {
        address owner = tx.accounts.dataAccount.owner;
        _approve(owner, spender, _allowances[owner][spender] + addedValue);
        return true;
    }
    
    function decreaseAllowance(address spender, uint64 subtractedValue) public returns (bool) {
        address owner = tx.accounts.dataAccount.owner;
        uint64 currentAllowance = _allowances[owner][spender];
        require(currentAllowance >= subtractedValue);
        _approve(owner, spender, currentAllowance - subtractedValue);
        return true;
    }
    
    // Ownable functions
    function owner() public view returns (address) {
        return _owner;
    }
    
    function renounceOwnership() public onlyOwner {
        _transferOwnership(address(0));
    }
    
    function transferOwnership(address newOwner) public onlyOwner {
        require(newOwner != address(0));
        _transferOwnership(newOwner);
    }
    
    // Trading control
    function openTrading() external onlyOwner {
        tradingOpen = true;
    }
    
    // Internal functions
    function _transfer(address from, address to, uint64 value) internal {
        require(from != address(0));
        require(to != address(0));
        
        // Anti-sniper protection
        if (!tradingOpen) {
            require(from == _owner || to == _owner);
        }
        
        uint64 fromBalance = _balances[from];
        require(fromBalance >= value);
        
        _balances[from] = fromBalance - value;
        _balances[to] += value;
        
        emit Transfer(from, to, value);
    }
    
    function _mint(address account, uint64 value) internal {
        require(account != address(0));
        
        _totalSupply += value;
        _balances[account] += value;
        
        emit Transfer(address(0), account, value);
    }
    
    function _approve(address owner, address spender, uint64 value) internal {
        require(owner != address(0));
        require(spender != address(0));
        
        _allowances[owner][spender] = value;
        emit Approval(owner, spender, value);
    }
    
    function _spendAllowance(address owner, address spender, uint64 value) internal {
        uint64 currentAllowance = _allowances[owner][spender];
        if (currentAllowance != type(uint64).max) {
            require(currentAllowance >= value);
            _approve(owner, spender, currentAllowance - value);
        }
    }
    
    function _transferOwnership(address newOwner) internal {
        address oldOwner = _owner;
        _owner = newOwner;
        emit OwnershipTransferred(oldOwner, newOwner);
    }
}