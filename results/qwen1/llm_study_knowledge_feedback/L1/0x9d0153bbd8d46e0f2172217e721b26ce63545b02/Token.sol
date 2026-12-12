@program_id("Token11111111111111111111111111111111111111")
contract Token {
    mapping(address => uint64) public balances;
    mapping(address => mapping(address => uint64)) public allowance;
    uint64 public totalSupply = 1500000000000;
    string public name = "Bondex";
    string public symbol = "BDXN";
    uint64 public decimals = 18;

    event Transfer(address from, address to, uint64 value);
    event Approval(address owner, address spender, uint64 value);

    @payer(payerAccount)
    constructor(@mutableSigner payerAccount) {
        balances[payerAccount.key] = totalSupply;
    }

    function balanceOf(address owner) public view returns(uint64) {
        return balances[owner];
    }

    function transfer(address sender, address to, uint64 value) public returns(bool) {
        require(balanceOf(sender) >= value);
        balances[to] += value;
        balances[sender] -= value;
        emit Transfer(sender, to, value);
        return true;
    }

    function transferFrom(address sender, address from, address to, uint64 value) public returns(bool) {
        require(balanceOf(from) >= value);
        require(allowance[from][sender] >= value);
        balances[to] += value;
        balances[from] -= value;
        emit Transfer(from, to, value);
        return true;
    }

    function approve(address sender, address spender, uint64 value) public returns (bool) {
        allowance[sender][spender] = value;
        emit Approval(sender, spender, value);
        return true;
    }
}