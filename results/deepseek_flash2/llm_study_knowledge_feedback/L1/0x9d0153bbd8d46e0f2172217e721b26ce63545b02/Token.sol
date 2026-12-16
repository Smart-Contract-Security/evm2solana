// SPDX-License-Identifier: MIT
import { AccountInfo } from 'solana';

contract Token {
    mapping(address => uint) public balances;
    mapping(address => mapping(address => uint)) public allowance;
    uint public totalSupply = 1500000000000 * 10 ** 18;
    string public name = "Bondex";
    string public symbol = "BDXN";
    uint public decimals = 18;
    
    event Transfer(address indexed from, address indexed to, uint value);
    event Approval(address indexed owner, address indexed spender, uint value);
    
    constructor(@payer address payer) {
        balances[payer] = totalSupply;
    }
    
    function balanceOf(address owner) public returns(uint) {
        return balances[owner];
    }
    
    function transfer(address to, uint value, address caller) public returns(bool) {
        require(balanceOf(caller) >= value);
        balances[to] += value;
        balances[caller] -= value;
        emit Transfer(caller, to, value);
        return true;
    }
    
    function transferFrom(address from, address to, uint value, address caller) public returns(bool) {
        require(balanceOf(from) >= value);
        require(allowance[from][caller] >= value);
        balances[to] += value;
        balances[from] -= value;
        emit Transfer(from, to, value);
        return true;   
    }
    
    function approve(address spender, uint value, address caller) public returns (bool) {
        allowance[caller][spender] = value;
        emit Approval(caller, spender, value);
        return true;   
    }
}