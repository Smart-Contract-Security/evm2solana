import "solana";

@program_id("SSCToken1111111111111111111111111111111111")
contract SSCToken {

    uint64 public constant MAX_SUPPLY = 8_000_000_000;

    string public name;
    string public symbol;
    uint64 public totalSupply;
    mapping(address => uint64) public balanceOf;
    mapping(address => mapping(address => uint64)) public allowance;

    event Transfer(address from, address to, uint64 amount);
    event Approval(address owner, address spender, uint64 amount);
    event TokensBurned(address from, uint64 amount);

    @payer(payer)
    @space(512)
    constructor(@mutableSigner payer) {
        name = "Super System Chain";
        symbol = "SSC";
        totalSupply = MAX_SUPPLY;
        balanceOf[payer] = MAX_SUPPLY;
        emit Transfer(address(0), payer, MAX_SUPPLY);
    }

    function transfer(address to, uint64 amount) external returns (bool) {
        address from = tx.accounts.dataAccount.key;
        require(balanceOf[from] >= amount, "insufficient balance");
        balanceOf[from] -= amount;
        balanceOf[to] += amount;
        emit Transfer(from, to, amount);
        return true;
    }

    function approve(address spender, uint64 amount) external returns (bool) {
        address owner = tx.accounts.dataAccount.key;
        allowance[owner][spender] = amount;
        emit Approval(owner, spender, amount);
        return true;
    }

    function transferFrom(address from, address to, uint64 amount) external returns (bool) {
        address spender = tx.accounts.dataAccount.key;
        require(allowance[from][spender] >= amount, "insufficient allowance");
        require(balanceOf[from] >= amount, "insufficient balance");
        allowance[from][spender] -= amount;
        balanceOf[from] -= amount;
        balanceOf[to] += amount;
        emit Transfer(from, to, amount);
        return true;
    }

    function burn(uint64 amount) external {
        address burner = tx.accounts.dataAccount.key;
        require(balanceOf[burner] >= amount, "insufficient balance");
        balanceOf[burner] -= amount;
        totalSupply -= amount;
        emit Transfer(burner, address(0), amount);
        emit TokensBurned(burner, amount);
    }
}