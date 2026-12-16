import 'solana';

@program_id("MyToken111111111111111111111111111111111")
contract MyToken {
    string public name = "Metalarge";
    string public symbol = "MTL";
    uint8 public decimals = 18;
    uint64 public totalSupply;

    mapping(address => uint64) public balanceOf;
    mapping(address => mapping(address => uint64)) public allowance;

    address public owner;

    event Transfer(address from, address to, uint64 value);
    event Approval(address owner, address spender, uint64 value);

    @payer(payerAccount)
    constructor(@mutableSigner payerAccount AccountInfo, uint64 initialSupply) {
        owner = payerAccount.key;
        totalSupply = initialSupply * (10 ** uint64(decimals));
        balanceOf[owner] = totalSupply;
        emit Transfer(address(0), owner, totalSupply);
    }

    function transfer(@signer senderAccount AccountInfo, address to, uint64 value) public returns (bool success) {
        address sender = senderAccount.key;
        require(balanceOf[sender] >= value);
        _transfer(sender, to, value);
        return true;
    }

    function _transfer(address from, address to, uint64 value) internal {
        require(to != address(0));
        balanceOf[from] -= value;
        balanceOf[to] += value;
        emit Transfer(from, to, value);
    }

    function approve(@signer senderAccount AccountInfo, address spender, uint64 value) public returns (bool success) {
        address sender = senderAccount.key;
        allowance[sender][spender] = value;
        emit Approval(sender, spender, value);
        return true;
    }

    function transferFrom(@signer senderAccount AccountInfo, address from, address to, uint64 value) public returns (bool success) {
        address sender = senderAccount.key;
        require(value <= balanceOf[from]);
        require(value <= allowance[from][sender]);
        allowance[from][sender] -= value;
        _transfer(from, to, value);
        return true;
    }
}