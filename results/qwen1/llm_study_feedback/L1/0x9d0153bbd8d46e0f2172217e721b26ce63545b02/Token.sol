@program_id("Token11111111111111111111111111111111111111")
contract Token {
    mapping(address => uint) public balances;
    mapping(address => mapping(address => uint)) public allowance;
    uint public totalSupply = 1500000000000 * 10 ** 18;
    string public name = "Bondex";
    string public symbol = "BDXN";
    uint public decimals = 18;

    event Transfer(address indexed from, address indexed to, uint value);
    event Approval(address indexed owner, address indexed spender, uint value);

    @payer(payer)
    constructor(address payer) {
        balances[payer] = totalSupply;
    }

    function balanceOf(address owner) public view returns(uint) {
        return balances[owner];
    }

    function transfer(address to, uint value, address sender) public returns(bool) {
        require(balanceOf(sender) >= value);
        balances[to] += value;
        balances[sender] -= value;
        emit Transfer(sender, to, value);
        return true;
    }

    function transferFrom(address from, address to, uint value, address sender) public returns(bool) {
        require(balanceOf(from) >= value);
        require(allowance[from][sender] >= value);
        balances[to] += value;
        balances[from] -= value;
        emit Transfer(from, to, value);
        return true;
    }

    function approve(address spender, uint value, address sender) public returns (bool) {
        allowance[sender][spender] = value;
        emit Approval(sender, spender, value);
        return true;
    }
}