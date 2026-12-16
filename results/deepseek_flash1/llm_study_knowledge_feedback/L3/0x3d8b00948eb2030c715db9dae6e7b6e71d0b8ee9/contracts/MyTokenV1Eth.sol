// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {AccountInfo} from "solana";

contract MyTokenV1Eth {
    uint8 private constant _DECIMALS = 18;
    
    address private _owner;
    string private _name;
    string private _symbol;
    uint8 private _decimals;
    uint64 private _totalSupply;
    mapping(address => uint64) private _balances;
    mapping(address => mapping(address => uint64)) private _allowances;
    
    event Transfer(address indexed from, address indexed to, uint64 value);
    event Approval(address indexed owner, address indexed spender, uint64 value);
    event OwnershipTransferred(address indexed previousOwner, address indexed newOwner);

    modifier onlyOwner() {
        require(tx.accounts.signer.key == _owner);
        _;
    }

    constructor() {
        _owner = tx.accounts.signer.key;
        _decimals = _DECIMALS;
    }

    function initialize(
        string memory name_,
        string memory symbol_,
        address initialRecipient,
        uint64 initialSupply
    ) public {
        require(bytes(_name).length == 0);
        _name = name_;
        _symbol = symbol_;
        _owner = tx.accounts.signer.key;
        _mint(initialRecipient, initialSupply);
    }

    function name() public view returns (string memory) {
        return _name;
    }

    function symbol() public view returns (string memory) {
        return _symbol;
    }

    function decimals() public pure returns (uint8) {
        return _DECIMALS;
    }

    function totalSupply() public view returns (uint64) {
        return _totalSupply;
    }

    function balanceOf(address account) public view returns (uint64) {
        return _balances[account];
    }

    function transfer(address to, uint64 amount) public returns (bool) {
        address owner = tx.accounts.signer.key;
        _transfer(owner, to, amount);
        return true;
    }

    function allowance(address owner, address spender) public view returns (uint64) {
        return _allowances[owner][spender];
    }

    function approve(address spender, uint64 amount) public returns (bool) {
        address owner = tx.accounts.signer.key;
        _approve(owner, spender, amount);
        return true;
    }

    function transferFrom(address from, address to, uint64 amount) public returns (bool) {
        address spender = tx.accounts.signer.key;
        _spendAllowance(from, spender, amount);
        _transfer(from, to, amount);
        return true;
    }

    function increaseAllowance(address spender, uint64 addedValue) public returns (bool) {
        address owner = tx.accounts.signer.key;
        _approve(owner, spender, allowance(owner, spender) + addedValue);
        return true;
    }

    function decreaseAllowance(address spender, uint64 subtractedValue) public returns (bool) {
        address owner = tx.accounts.signer.key;
        uint64 currentAllowance = allowance(owner, spender);
        require(currentAllowance >= subtractedValue);
        unchecked {
            _approve(owner, spender, currentAllowance - subtractedValue);
        }
        return true;
    }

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

    function _transfer(address from, address to, uint64 amount) internal {
        require(from != address(0));
        require(to != address(0));

        uint64 fromBalance = _balances[from];
        require(fromBalance >= amount);
        unchecked {
            _balances[from] = fromBalance - amount;
            _balances[to] += amount;
        }

        emit Transfer(from, to, amount);
    }

    function _mint(address account, uint64 amount) internal {
        require(account != address(0));

        _totalSupply += amount;
        unchecked {
            _balances[account] += amount;
        }
        emit Transfer(address(0), account, amount);
    }

    function _burn(address account, uint64 amount) internal {
        require(account != address(0));

        uint64 accountBalance = _balances[account];
        require(accountBalance >= amount);
        unchecked {
            _balances[account] = accountBalance - amount;
            _totalSupply -= amount;
        }

        emit Transfer(account, address(0), amount);
    }

    function _approve(address owner, address spender, uint64 amount) internal {
        require(owner != address(0));
        require(spender != address(0));

        _allowances[owner][spender] = amount;
        emit Approval(owner, spender, amount);
    }

    function _spendAllowance(address owner, address spender, uint64 amount) internal {
        uint64 currentAllowance = allowance(owner, spender);
        if (currentAllowance != type(uint64).max) {
            require(currentAllowance >= amount);
            unchecked {
                _approve(owner, spender, currentAllowance - amount);
            }
        }
    }

    function _transferOwnership(address newOwner) internal {
        address oldOwner = _owner;
        _owner = newOwner;
        emit OwnershipTransferred(oldOwner, newOwner);
    }
}