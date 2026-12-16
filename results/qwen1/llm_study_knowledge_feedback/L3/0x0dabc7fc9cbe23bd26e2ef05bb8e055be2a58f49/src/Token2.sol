@program_id("SeerdexToken111111111111111111111111111111111")
contract SeerdexToken {
    string public name;
    string public symbol;
    uint8 public decimals;

    uint64 public constant projectDevReserve = 4_800_000_000 ether;
    uint64 public constant ecosystemRewardsReserve = 3_000_000_000 ether;
    uint64 public constant marketingReserve = 8_000_000_000 ether;
    uint64 public constant stakingReserve = 1_200_000_000 ether;
    uint64 public constant liquidityReserve = 3_000_000_000 ether;

    uint64 public totalSupply;
    mapping(address => uint64) public balanceOf;
    mapping(address => mapping(address => uint64)) public allowance;

    event Transfer(address indexed from, address indexed to, uint64 value);
    event Approval(address indexed owner, address indexed spender, uint64 value);

    @payer(payer)
    constructor() {
        name = "SeerDEX";
        symbol = "SEERX";
        decimals = 18;

        _mint(address"7xKXtg2CW87d97TXJSDpbD5jBkheTqA83TZRuJosgAsU", projectDevReserve);
        _mint(address"DpRzGFn3gkhfEoQmPbFwCqV3vN5sYHnMqZ1X2Y3Z4W5V", ecosystemRewardsReserve);
        _mint(address"9a4hF3cE2bD1eF5gH6iJ7kL8mN9oP0qR1sT2uV3wX4yZ", marketingReserve);
        _mint(address"5bRtY1uI2oP3aS4dF5gH6jK7lZ8xC9vB0nM1qW2eR3tY", stakingReserve);
        _mint(address"Cv1dE2fG3hI4jK5lM6nO7pQ8rS9tU0vW1xY2zA3bC4dE", liquidityReserve);
    }

    function _mint(address account, uint64 amount) internal {
        require(account != address(0));
        totalSupply += amount;
        balanceOf[account] += amount;
        emit Transfer(address(0), account, amount);
    }

    function transfer(address to, uint64 amount) public returns (bool) {
        require(to != address(0));
        require(balanceOf[tx.accounts.dataAccount.key] >= amount);
        balanceOf[tx.accounts.dataAccount.key] -= amount;
        balanceOf[to] += amount;
        emit Transfer(tx.accounts.dataAccount.key, to, amount);
        return true;
    }

    function approve(address spender, uint64 amount) public returns (bool) {
        require(spender != address(0));
        allowance[tx.accounts.dataAccount.key][spender] = amount;
        emit Approval(tx.accounts.dataAccount.key, spender, amount);
        return true;
    }

    function transferFrom(address from, address to, uint64 amount) public returns (bool) {
        require(from != address(0));
        require(to != address(0));
        require(balanceOf[from] >= amount);
        require(allowance[from][tx.accounts.dataAccount.key] >= amount);
        balanceOf[from] -= amount;
        balanceOf[to] += amount;
        allowance[from][tx.accounts.dataAccount.key] -= amount;
        emit Transfer(from, to, amount);
        return true;
    }

    function burn(uint64 amount) public {
        require(balanceOf[tx.accounts.dataAccount.key] >= amount);
        balanceOf[tx.accounts.dataAccount.key] -= amount;
        totalSupply -= amount;
        emit Transfer(tx.accounts.dataAccount.key, address(0), amount);
    }

    function burnFrom(address account, uint64 amount) public {
        require(account != address(0));
        require(balanceOf[account] >= amount);
        require(allowance[account][tx.accounts.dataAccount.key] >= amount);
        balanceOf[account] -= amount;
        totalSupply -= amount;
        allowance[account][tx.accounts.dataAccount.key] -= amount;
        emit Transfer(account, address(0), amount);
    }
}