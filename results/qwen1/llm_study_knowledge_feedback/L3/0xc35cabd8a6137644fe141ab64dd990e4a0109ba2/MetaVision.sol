import 'solana';

@program_id("MetaVision111111111111111111111111111111111")
contract MetaVision {
    string public name;
    string public symbol;
    uint8 public decimals;
    uint64 public totalSupply;
    bool public tradingOpen;
    address public owner;

    mapping(address => uint64) public balanceOf;
    mapping(address => mapping(address => uint64)) public allowance;

    event Transfer(address from, address to, uint64 value);
    event Approval(address owner, address spender, uint64 value);

    @payer(payer)
    constructor(@mutableSigner payer) {
        name = "MetaVision";
        symbol = "MV";
        decimals = 18;
        tradingOpen = false;
        owner = tx.accounts.payer.key;
        _mint(owner, 1000000000 * (uint64(10) ** uint64(decimals)));
    }

    @account(payer)
    function openTrading() external {
        require(tx.accounts.payer.key == owner);
        tradingOpen = true;
    }

    @account(payer)
    function transfer(address to, uint64 value) external returns (bool) {
        _update(tx.accounts.payer.key, to, value);
        return true;
    }

    @account(payer)
    function approve(address spender, uint64 value) external returns (bool) {
        allowance[tx.accounts.payer.key][spender] = value;
        emit Approval(tx.accounts.payer.key, spender, value);
        return true;
    }

    @account(payer)
    function transferFrom(address from, address to, uint64 value) external returns (bool) {
        uint64 currentAllowance = allowance[from][tx.accounts.payer.key];
        require(currentAllowance >= value);
        allowance[from][tx.accounts.payer.key] = currentAllowance - value;
        _update(from, to, value);
        return true;
    }

    function _update(address from, address to, uint64 value) internal {
        if (!tradingOpen) {
            require(from == owner || to == owner);
        }
        if (from != address(0)) {
            require(balanceOf[from] >= value);
            balanceOf[from] -= value;
        }
        if (to != address(0)) {
            balanceOf[to] += value;
        }
        emit Transfer(from, to, value);
    }

    function _mint(address to, uint64 value) internal {
        totalSupply += value;
        balanceOf[to] += value;
        emit Transfer(address(0), to, value);
    }
}