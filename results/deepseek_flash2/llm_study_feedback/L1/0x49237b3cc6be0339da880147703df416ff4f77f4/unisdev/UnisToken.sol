// SPDX-License-Identifier: MIT
// Objectized Asset: onchain objects, not just tokens or NFTs.
// https://x.com/unisdotdev
pragma solidity 0.8.34;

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
        require(msg.sender == admin, "not admin"); 
        _; 
    }

    constructor() {
        admin = msg.sender;
        balanceOf[msg.sender] = SUPPLY;
        emit Transfer(address(0), msg.sender, SUPPLY);
    }

    function approve(address spender, uint256 value) external returns (bool) {
        allowance[msg.sender][spender] = value;
        emit Approval(msg.sender, spender, value);
        return true;
    }

    function transfer(address to, uint256 value) external returns (bool) {
        _move(msg.sender, to, value);
        return true;
    }

    function transferFrom(address from, address to, uint256 value) external returns (bool) {
        uint256 a = allowance[from][msg.sender];
        if (a != type(uint256).max) {
            require(a >= value, "insufficient allowance");
            unchecked { allowance[from][msg.sender] = a - value; }
        }
        _move(from, to, value);
        return true;
    }

    function _move(address from, address to, uint256 value) internal {
        require(to != address(0), "zero address");
        require(balanceOf[from] >= value, "insufficient balance");
        require(live || from == admin || to == admin, "not live");
        unchecked {
            balanceOf[from] -= value;
            balanceOf[to]   += value;
        }
        emit Transfer(from, to, value);
    }

    function incinerate(uint256 value) external {
        require(balanceOf[msg.sender] >= value, "insufficient balance");
        unchecked {
            balanceOf[msg.sender] -= value;
            totalSupply -= value;
        }
        emit Transfer(msg.sender, address(0), value);
        emit Incinerated(msg.sender, value);
    }

    function setTreasury(address t) external onlyAdmin {
        require(t != address(0), "zero address");
        emit TreasurySet(treasury, t);
        treasury = t;
    }

    function ignite() external onlyAdmin {
        require(!live, "already live");
        live = true;
        emit Ignited(uint64(block.timestamp));
    }

    function sweepEth(address payable to, uint256 amount) external onlyAdmin {
        require(to != address(0), "zero address");
        emit EthSwept(to, amount);
    }

    function passAdmin(address next) external onlyAdmin {
        require(next != address(0), "zero address");
        emit AdminPassed(admin, next);
        admin = next;
    }

    function cedeAdmin() external onlyAdmin {
        emit AdminPassed(admin, address(0));
        admin = address(0);
    }
}