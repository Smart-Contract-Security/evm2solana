// SPDX-License-Identifier: MIT

import "solana";

@program_id("MetaVisionProgram11111111111111111111111111")
contract MetaVision {
    // Token metadata
    string public name = "MetaVision";
    string public symbol = "MV";
    uint8 public decimals = 9;
    uint256 public totalSupply;
    
    // Balances and allowances
    mapping(address => uint256) public balanceOf;
    mapping(address => mapping(address => uint256)) public allowance;
    
    // Anti-sniper protection
    bool public tradingOpen = false;
    address public owner;
    
    // Events
    event Transfer(address indexed from, address indexed to, uint256 value);
    event Approval(address indexed owner, address indexed spender, uint256 value);
    
    constructor(@Payer address payer, address owner_) {
        owner = owner_;
        uint256 initialSupply = 1000000000 * 10 ** uint256(decimals);
        totalSupply = initialSupply;
        balanceOf[owner] = initialSupply;
        emit Transfer(address(0), owner, initialSupply);
    }
    
    modifier onlyOwner() {
        require(tx.accounts.dataAccount.key == owner, "Not owner");
        _;
    }
    
    function openTrading() external onlyOwner {
        tradingOpen = true;
    }
    
    function transfer(address to, uint256 value) external returns (bool) {
        address from = tx.accounts.dataAccount.key;
        _transfer(from, to, value);
        return true;
    }
    
    function transferFrom(address from, address to, uint256 value) external returns (bool) {
        address spender = tx.accounts.dataAccount.key;
        uint256 currentAllowance = allowance[from][spender];
        require(currentAllowance >= value, "ERC20: insufficient allowance");
        allowance[from][spender] = currentAllowance - value;
        _transfer(from, to, value);
        return true;
    }
    
    function approve(address spender, uint256 value) external returns (bool) {
        address owner_ = tx.accounts.dataAccount.key;
        allowance[owner_][spender] = value;
        emit Approval(owner_, spender, value);
        return true;
    }
    
    function _transfer(address from, address to, uint256 value) internal {
        require(from != address(0), "ERC20: transfer from zero address");
        require(to != address(0), "ERC20: transfer to zero address");
        
        // Anti-sniper check
        if (!tradingOpen) {
            require(from == owner || to == owner, "Trading not open yet");
        }
        
        uint256 fromBalance = balanceOf[from];
        require(fromBalance >= value, "ERC20: transfer amount exceeds balance");
        balanceOf[from] = fromBalance - value;
        balanceOf[to] += value;
        
        emit Transfer(from, to, value);
    }
    
    function _mint(address to, uint256 value) internal {
        require(to != address(0), "ERC20: mint to zero address");
        totalSupply += value;
        balanceOf[to] += value;
        emit Transfer(address(0), to, value);
    }
}