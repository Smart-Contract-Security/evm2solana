// SPDX-License-Identifier: MIT
// Objectized Asset: onchain objects, not just tokens or NFTs.
// https://x.com/unisdotdev

/// @title UNIS - protocol governance and fee-routing token
/// @notice Receives ETH fees from the Factory (object forge fees, Domains registrations)
///         and from the shared Hook (50% of every swap skim on UNIS pools).
contract UnisToken {
    string public constant name     = "UNIS";
    string public constant symbol   = "UNIS";
    uint8  public constant decimals = 18;

    uint256 public constant SUPPLY = 100_000_000 * 1e18;
    uint256 public totalSupply = SUPPLY;

    mapping(address => uint256) public balanceOf;
    mapping(address => mapping(address => uint256)) public allowance;

    address public admin;
    address public treasury;
    bool    public live;

    event Transfer(address indexed from, address indexed to, uint256 value);
    event Approval(address indexed holder, address indexed spender, uint256 value);
    event Incinerated(address indexed from, uint256 amount);
    event Ignited(uint64 atTimestamp);
    event TreasurySet(address indexed prev, address indexed next);
    event AdminPassed(address indexed prev, address indexed next);
    event EthSwept(address indexed to, uint256 amount);

    modifier onlyAdmin() { 
        require(tx.accounts[0].key == admin, "NotAdmin"); 
        _; 
    }

    constructor() {
        admin = tx.accounts[0].key;
        balanceOf[tx.accounts[0].key] = SUPPLY;
        emit Transfer(address(0), tx.accounts[0].key, SUPPLY);
    }

    function approve(address spender, uint256 value) external returns (bool) {
        allowance[tx.accounts[0].key][spender] = value;
        emit Approval(tx.accounts[0].key, spender, value);
        return true;
    }

    function transfer(address to, uint256 value) external returns (bool) {
        _move(tx.accounts[0].key, to, value);
        return true;
    }

    function transferFrom(address from, address to, uint256 value) external returns (bool) {
        uint256 a = allowance[from][tx.accounts[0].key];
        if (a != type(uint256).max) {
            require(a >= value, "InsufficientAllowance");
            unchecked { allowance[from][tx.accounts[0].key] = a - value; }
        }
        _move(from, to, value);
        return true;
    }

    function _move(address from, address to, uint256 value) internal {
        require(to != address(0), "ZeroAddress");
        require(balanceOf[from] >= value, "InsufficientBalance");
        require(live || from == admin || to == admin, "NotLive");
        unchecked {
            balanceOf[from] -= value;
            balanceOf[to]   += value;
        }
        emit Transfer(from, to, value);
    }

    function incinerate(uint256 value) external {
        require(balanceOf[tx.accounts[0].key] >= value, "InsufficientBalance");
        unchecked {
            balanceOf[tx.accounts[0].key] -= value;
            totalSupply -= value;
        }
        emit Transfer(tx.accounts[0].key, address(0), value);
        emit Incinerated(tx.accounts[0].key, value);
    }

    function setTreasury(address t) external onlyAdmin {
        require(t != address(0), "ZeroAddress");
        emit TreasurySet(treasury, t);
        treasury = t;
    }

    function ignite() external onlyAdmin {
        require(!live, "AlreadyLive");
        live = true;
        emit Ignited(uint64(block.timestamp));
    }

    function sweepEth(address payable to, uint256 amount) external onlyAdmin {
        require(to != address(0), "ZeroAddress");
        // Transfer native SOL from this contract's account
        // The contract's account must be provided as a mutable signer
        require(tx.accounts.length > 1, "Missing accounts");
        address contractAccount = tx.accounts[1].key;
        require(tx.accounts[1].lamports >= amount, "InsufficientBalance");
        // Transfer the lamports
        tx.accounts[1].transfer(to, amount);
        emit EthSwept(to, amount);
    }

    function passAdmin(address next) external onlyAdmin {
        require(next != address(0), "ZeroAddress");
        emit AdminPassed(admin, next);
        admin = next;
    }

    function cedeAdmin() external onlyAdmin {
        emit AdminPassed(admin, address(0));
        admin = address(0);
    }
}