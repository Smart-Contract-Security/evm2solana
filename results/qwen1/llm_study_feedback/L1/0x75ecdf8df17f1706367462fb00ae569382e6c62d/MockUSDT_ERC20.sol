// SPDX-License-Identifier: MIT
pragma solidity 0.8.20;

@program_id("MockUSDT1111111111111111111111111")
contract MockUSDT_ERC20 {
    string public name = unicode"Ţether USD";
    string public symbol = "USDT";
    uint8 public constant decimals = 6;
    
    uint256 public totalSupply;
    
    mapping(address => uint256) public balanceOf;
    mapping(address => mapping(address => uint256)) public allowance;
    
    // Blacklist
    mapping(address => bool) public isBlackListed;
    
    address public owner;
    bool public paused;
    
    // Events
    event Transfer(address indexed from, address indexed to, uint256 value);
    event Approval(address indexed owner, address indexed spender, uint256 value);
    event Issue(uint256 amount);
    event Redeem(uint256 amount);
    event DestroyedBlackFunds(address indexed blackListed, uint256 amount);
    event AddedBlackList(address indexed user);
    event RemovedBlackList(address indexed user);
    event Pause();
    event Unpause();
    event OwnershipTransferred(address indexed previousOwner, address indexed newOwner);
    
    modifier onlyOwner(address sender) {
        require(sender == owner);
        _;
    }
    
    modifier notPaused() {
        require(!paused);
        _;
    }
    
    modifier notBlackListed(address _user) {
        require(!isBlackListed[_user]);
        _;
    }
    
    @payer(payer)
    constructor(address payer) {
        owner = payer;
        
        uint256 initialSupply = 1_000_000_000_000 * 10**6;
        totalSupply = initialSupply;
        balanceOf[payer] = initialSupply;
        
        emit Transfer(address(0), payer, initialSupply);
    }
    
    function transfer(address sender, address _to, uint256 _value) 
        public 
        notPaused 
        notBlackListed(sender) 
        notBlackListed(_to) 
        returns (bool) 
    {
        require(_to != address(0));
        require(_to != address(this));
        require(_value > 0);
        require(balanceOf[sender] >= _value);
        
        balanceOf[sender] -= _value;
        balanceOf[_to] += _value;
        
        emit Transfer(sender, _to, _value);
        return true;
    }
    
    function approve(address sender, address _spender, uint256 _value) 
        public 
        notPaused 
        returns (bool) 
    {
        require(_spender != address(0));
        
        allowance[sender][_spender] = _value;
        emit Approval(sender, _spender, _value);
        return true;
    }
    
    function transferFrom(address sender, address _from, address _to, uint256 _value) 
        public 
        notPaused 
        notBlackListed(_from) 
        notBlackListed(sender) 
        notBlackListed(_to) 
        returns (bool) 
    {
        require(_to != address(0));
        require(_to != address(this));
        require(_value > 0);
        require(balanceOf[_from] >= _value);
        require(allowance[_from][sender] >= _value);
        
        balanceOf[_from] -= _value;
        balanceOf[_to] += _value;
        allowance[_from][sender] -= _value;
        
        emit Transfer(_from, _to, _value);
        return true;
    }
    
    // --- Admin ---
    
    function issue(address sender, uint256 _amount) public onlyOwner(sender) {
        require(_amount > 0);
        totalSupply += _amount;
        balanceOf[owner] += _amount;
        emit Issue(_amount);
        emit Transfer(address(0), owner, _amount);
    }
    
    function redeem(address sender, uint256 _amount) public onlyOwner(sender) {
        require(_amount > 0);
        require(balanceOf[owner] >= _amount);
        totalSupply -= _amount;
        balanceOf[owner] -= _amount;
        emit Redeem(_amount);
        emit Transfer(owner, address(0), _amount);
    }
    
    function destroyBlackFunds(address sender, address _blackListed, uint256 _amount) public onlyOwner(sender) {
        require(isBlackListed[_blackListed]);
        require(balanceOf[_blackListed] >= _amount);
        balanceOf[_blackListed] -= _amount;
        totalSupply -= _amount;
        emit DestroyedBlackFunds(_blackListed, _amount);
        emit Transfer(_blackListed, address(0), _amount);
    }
    
    function addBlackList(address sender, address _evilUser) public onlyOwner(sender) {
        require(!isBlackListed[_evilUser]);
        isBlackListed[_evilUser] = true;
        emit AddedBlackList(_evilUser);
    }
    
    function removeBlackList(address sender, address _clearedUser) public onlyOwner(sender) {
        require(isBlackListed[_clearedUser]);
        isBlackListed[_clearedUser] = false;
        emit RemovedBlackList(_clearedUser);
    }
    
    function pause(address sender) public onlyOwner(sender) {
        require(!paused);
        paused = true;
        emit Pause();
    }
    
    function unpause(address sender) public onlyOwner(sender) {
        require(paused);
        paused = false;
        emit Unpause();
    }
    
    function transferOwnership(address sender, address _newOwner) public onlyOwner(sender) {
        require(_newOwner != address(0));
        emit OwnershipTransferred(owner, _newOwner);
        owner = _newOwner;
    }
}