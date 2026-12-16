// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "solana";

contract MyToken {
    string public name = "Metalarge";
    string public symbol = "MTL";
    uint8 public decimals = 18;
    uint64 public totalSupply;

    mapping(address => uint64) public balanceOf;
    mapping(address => mapping(address => uint64)) public allowance;

    address public owner;

    constructor(@Payer address payer, uint64 initialSupply) {
        owner = payer;
        totalSupply = initialSupply * (10 ** uint64(decimals));
        balanceOf[owner] = totalSupply;
        emit Transfer(address(0), owner, totalSupply);
    }

    event Transfer(address indexed from, address indexed to, uint64 value);
    event Approval(address indexed owner, address indexed spender, uint64 value);

    function transfer(address to, uint64 value) public returns (bool success) {
        require(balanceOf[msg.sender] >= value);
        _transfer(msg.sender, to, value);
        return true;
    }

    function _transfer(address from, address to, uint64 value) internal {
        require(to != address(0));
        balanceOf[from] -= value;
        balanceOf[to] += value;
        emit Transfer(from, to, value);
    }

    function approve(address spender, uint64 value) public returns (bool success) {
        allowance[msg.sender][spender] = value;
        emit Approval(msg.sender, spender, value);
        return true;
    }

    function transferFrom(address from, address to, uint64 value) public returns (bool success) {
        require(value <= balanceOf[from]);
        require(value <= allowance[from][msg.sender]);
        allowance[from][msg.sender] -= value;
        _transfer(from, to, value);
        return true;
    }
}