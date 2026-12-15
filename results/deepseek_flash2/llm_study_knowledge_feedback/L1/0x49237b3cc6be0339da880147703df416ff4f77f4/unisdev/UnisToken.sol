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
        if (adminStorage != admin) {
            revert("NotAdmin");
        }
        _; 
    }

    address private adminStorage;

    constructor() {
        admin = tx.accounts.dataAccount.key;
        adminStorage = tx.accounts.dataAccount.key;
        balanceOf[tx.accounts.dataAccount.key] = SUPPLY;
        emit Transfer(address(0), tx.accounts.dataAccount.key, SUPPLY);
    }

    function approve(address spender, uint256 value) external returns (bool) {
        allowance[tx.accounts.dataAccount.key][spender] = value;
        emit Approval(tx.accounts.dataAccount.key, spender, value);
        return true;
    }

    function transfer(address to, uint256 value) external returns (bool) {
        _move(tx.accounts.dataAccount.key, to, value);
        return true;
    }

    function transferFrom(address from, address to, uint256 value) external returns (bool) {
        uint256 a = allowance[from][tx.accounts.dataAccount.key];
        if (a != type(uint256).max) {
            if (a < value) {
                revert("InsufficientAllowance");
            }
            unchecked { allowance[from][tx.accounts.dataAccount.key] = a - value; }
        }
        _move(from, to, value);
        return true;
    }

    function _move(address from, address to, uint256 value) internal {
        if (to == address(0)) {
            revert("ZeroAddress");
        }
        if (balanceOf[from] < value) {
            revert("InsufficientBalance");
        }
        if (!live && from != admin && to != admin) {
            revert("NotLive");
        }
        unchecked {
            balanceOf[from] -= value;
            balanceOf[to]   += value;
        }
        emit Transfer(from, to, value);
    }

    function incinerate(uint256 value) external {
        if (balanceOf[tx.accounts.dataAccount.key] < value) {
            revert("InsufficientBalance");
        }
        unchecked {
            balanceOf[tx.accounts.dataAccount.key] -= value;
            totalSupply -= value;
        }
        emit Transfer(tx.accounts.dataAccount.key, address(0), value);
        emit Incinerated(tx.accounts.dataAccount.key, value);
    }

    function setTreasury(address t) external onlyAdmin {
        if (t == address(0)) {
            revert("ZeroAddress");
        }
        emit TreasurySet(treasury, t);
        treasury = t;
    }

    function ignite() external onlyAdmin {
        if (live) {
            revert("AlreadyLive");
        }
        live = true;
        emit Ignited(uint64(block.timestamp));
    }

    function sweepEth(address payable to, uint256 amount) external onlyAdmin {
        if (to == address(0)) {
            revert("ZeroAddress");
        }
        // Transfer lamports to the destination account
        // Use the lamports field from the AccountInfo struct directly
        tx.accounts.dataAccount.lamports -= amount;
        // Note: The destination account's lamports need to be increased via a system call
        // This is a simplified version - in practice, you'd need to use a system program call
        emit EthSwept(to, amount);
    }

    function passAdmin(address next) external onlyAdmin {
        if (next == address(0)) {
            revert("ZeroAddress");
        }
        emit AdminPassed(admin, next);
        admin = next;
        adminStorage = next;
    }

    function cedeAdmin() external onlyAdmin {
        emit AdminPassed(admin, address(0));
        admin = address(0);
        adminStorage = address(0);
    }
}