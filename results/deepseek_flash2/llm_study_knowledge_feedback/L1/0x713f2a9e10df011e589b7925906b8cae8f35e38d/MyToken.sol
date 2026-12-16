// SPDX-License-Identifier: MIT

import { AccountInfo } from 'solana';

contract MyToken {
    string public name = "Metalarge";
    string public symbol = "MTL";
    uint8 public decimals = 18;
    uint64 public totalSupply;

    mapping(address => uint64) public balanceOf;
    mapping(address => mapping(address => uint64)) public allowance;

    address public owner;

    event Transfer(address indexed from, address indexed to, uint64 value);
    event Approval(address indexed owner, address indexed spender, uint64 value);

    constructor(@payer address payer, uint64 initialSupply) {
        owner = payer;
        totalSupply = initialSupply * 10 ** uint64(decimals);
        balanceOf[owner] = totalSupply;
        emit Transfer(address(0), owner, totalSupply);
    }

    function transfer(address to, uint64 value) public returns (bool success) {
        require(balanceOf[tx.accounts.dataAccount.key] >= value, "Insufficient balance");
        _transfer(tx.accounts.dataAccount.key, to, value);
        return true;
    }

    function _transfer(address from, address to, uint64 value) internal {
        require(to != address(0), "Invalid address");
        balanceOf[from] -= value;
        balanceOf[to] += value;
        emit Transfer(from, to, value);
    }

    function approve(address spender, uint64 value) public returns (bool success) {
        allowance[tx.accounts.dataAccount.key][spender] = value;
        emit Approval(tx.accounts.dataAccount.key, spender, value);
        return true;
    }

    function transferFrom(address from, address to, uint64 value) public returns (bool success) {
        require(value <= balanceOf[from], "Insufficient balance");
        require(value <= allowance[from][tx.accounts.dataAccount.key], "Allowance exceeded");
        allowance[from][tx.accounts.dataAccount.key] -= value;
        _transfer(from, to, value);
        return true;
    }
}