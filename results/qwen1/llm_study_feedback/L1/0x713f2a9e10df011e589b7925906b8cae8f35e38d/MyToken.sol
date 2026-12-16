// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

@program_id("MyToken111111111111111111111111111111111111")
contract MyToken {
    string public name = "Metalarge";
    string public symbol = "MTL";
    uint8 public decimals = 18;
    uint256 public totalSupply;

    mapping(address => uint256) public balanceOf;
    mapping(address => mapping(address => uint256)) public allowance;

    address public owner;

    @payer(payer)
    constructor(uint256 initialSupply, address payer) {
        owner = tx.accounts[payer].key;
        totalSupply = initialSupply * (10 ** uint256(decimals));
        balanceOf[owner] = totalSupply;
        emit Transfer(address(0), owner, totalSupply);
    }

    event Transfer(address indexed from, address indexed to, uint256 value);
    event Approval(address indexed owner, address indexed spender, uint256 value);

    function transfer(address to, uint256 value) public returns (bool success) {
        address sender = msg.sender;
        require(balanceOf[sender] >= value);
        _transfer(sender, to, value);
        return true;
    }

    function _transfer(address from, address to, uint256 value) internal {
        require(to != address(0));
        balanceOf[from] -= value;
        balanceOf[to] += value;
        emit Transfer(from, to, value);
    }

    function approve(address spender, uint256 value) public returns (bool success) {
        address sender = msg.sender;
        allowance[sender][spender] = value;
        emit Approval(sender, spender, value);
        return true;
    }

    function transferFrom(address from, address to, uint256 value) public returns (bool success) {
        address sender = msg.sender;
        require(value <= balanceOf[from]);
        require(value <= allowance[from][sender]);
        allowance[from][sender] -= value;
        _transfer(from, to, value);
        return true;
    }
}