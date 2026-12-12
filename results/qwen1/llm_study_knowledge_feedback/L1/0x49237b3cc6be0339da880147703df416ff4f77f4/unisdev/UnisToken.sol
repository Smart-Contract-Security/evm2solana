import 'solana';

@program_id("UnisToken1111111111111111111111111111111111")
contract UnisToken {
    string public constant name     = "UNIS";
    string public constant symbol   = "UNIS";
    uint8  public constant decimals = 18;

    uint64 public constant SUPPLY = 100_000_000;
    uint64 public totalSupply = SUPPLY;

    mapping(address => uint64) public balanceOf;
    mapping(address => mapping(address => uint64)) public allowance;

    address public admin;
    address public treasury;
    bool    public live;

    event Transfer(address from, address to, uint64 value);
    event Approval(address holder, address spender, uint64 value);
    event Incinerated(address from, uint64 amount);
    event Ignited(uint64 atTimestamp);
    event TreasurySet(address prev, address next);
    event AdminPassed(address prev, address next);
    event EthSwept(address to, uint64 amount);

    @payer(payerAccount)
    @space(512)
    constructor(@signer payerAccount) {
        admin = payerAccount;
        balanceOf[payerAccount] = SUPPLY;
        emit Transfer(address(0), payerAccount, SUPPLY);
    }

    function approve(address spender, uint64 value) external returns (bool) {
        address sender = tx.accounts.dataAccount.key;
        allowance[sender][spender] = value;
        emit Approval(sender, spender, value);
        return true;
    }

    function transfer(address to, uint64 value) external returns (bool) {
        address sender = tx.accounts.dataAccount.key;
        _move(sender, to, value);
        return true;
    }

    function transferFrom(address from, address to, uint64 value) external returns (bool) {
        address sender = tx.accounts.dataAccount.key;
        uint64 a = allowance[from][sender];
        if (a != type(uint64).max) {
            require(a >= value);
            unchecked { allowance[from][sender] = a - value; }
        }
        _move(from, to, value);
        return true;
    }

    function _move(address from, address to, uint64 value) internal {
        require(to != address(0));
        require(balanceOf[from] >= value);
        require(live || from == admin || to == admin);
        unchecked {
            balanceOf[from] -= value;
            balanceOf[to]   += value;
        }
        emit Transfer(from, to, value);
    }

    function incinerate(uint64 value) external {
        address sender = tx.accounts.dataAccount.key;
        require(balanceOf[sender] >= value);
        unchecked {
            balanceOf[sender] -= value;
            totalSupply -= value;
        }
        emit Transfer(sender, address(0), value);
        emit Incinerated(sender, value);
    }

    function setTreasury(address t) external {
        address sender = tx.accounts.dataAccount.key;
        require(sender == admin);
        require(t != address(0));
        emit TreasurySet(treasury, t);
        treasury = t;
    }

    function ignite() external {
        address sender = tx.accounts.dataAccount.key;
        require(sender == admin);
        require(!live);
        live = true;
        emit Ignited(uint64(block.timestamp));
    }

    function passAdmin(address next) external {
        address sender = tx.accounts.dataAccount.key;
        require(sender == admin);
        require(next != address(0));
        emit AdminPassed(admin, next);
        admin = next;
    }

    function cedeAdmin() external {
        address sender = tx.accounts.dataAccount.key;
        require(sender == admin);
        emit AdminPassed(admin, address(0));
        admin = address(0);
    }
}