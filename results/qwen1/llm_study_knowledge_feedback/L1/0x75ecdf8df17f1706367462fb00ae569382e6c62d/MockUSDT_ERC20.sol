@program_id("MockUSDT1111111111111111111111111111111")
contract MockUSDT_ERC20 {
    string public name = unicode"Ţether USD";
    string public symbol = "USDT";
    uint8 public constant decimals = 6;

    uint64 public totalSupply;

    mapping(address => uint64) public balanceOf;
    mapping(address => mapping(address => uint64)) public allowance;

    mapping(address => bool) public isBlackListed;

    address public owner;
    bool public paused;

    event Transfer(address from, address to, uint64 value);
    event Approval(address owner, address spender, uint64 value);
    event Issue(uint64 amount);
    event Redeem(uint64 amount);
    event DestroyedBlackFunds(address blackListed, uint64 amount);
    event AddedBlackList(address user);
    event RemovedBlackList(address user);
    event Pause();
    event Unpause();
    event OwnershipTransferred(address previousOwner, address newOwner);

    @payer(payer)
    @space(1024)
    constructor(@mutableSigner payer AccountInfo) {
        owner = payer.key;

        uint64 initialSupply = 1_000_000_000_000 * 10**6;
        totalSupply = initialSupply;
        balanceOf[payer.key] = initialSupply;

        emit Transfer(address(0), payer.key, initialSupply);
    }

    modifier onlyOwner() {
        require(tx.accounts.dataAccount.key == owner);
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

    function transfer(address _to, uint64 _value)
        public
        notPaused
        notBlackListed(tx.accounts.dataAccount.key)
        notBlackListed(_to)
        returns (bool)
    {
        require(_to != address(0));
        require(_to != tx.accounts.dataAccount.key);
        require(_value > 0);
        require(balanceOf[tx.accounts.dataAccount.key] >= _value);

        balanceOf[tx.accounts.dataAccount.key] -= _value;
        balanceOf[_to] += _value;

        emit Transfer(tx.accounts.dataAccount.key, _to, _value);
        return true;
    }

    function approve(address _spender, uint64 _value)
        public
        notPaused
        returns (bool)
    {
        require(_spender != address(0));

        allowance[tx.accounts.dataAccount.key][_spender] = _value;
        emit Approval(tx.accounts.dataAccount.key, _spender, _value);
        return true;
    }

    function transferFrom(address _from, address _to, uint64 _value)
        public
        notPaused
        notBlackListed(_from)
        notBlackListed(tx.accounts.dataAccount.key)
        notBlackListed(_to)
        returns (bool)
    {
        require(_to != address(0));
        require(_to != tx.accounts.dataAccount.key);
        require(_value > 0);
        require(balanceOf[_from] >= _value);
        require(allowance[_from][tx.accounts.dataAccount.key] >= _value);

        balanceOf[_from] -= _value;
        balanceOf[_to] += _value;
        allowance[_from][tx.accounts.dataAccount.key] -= _value;

        emit Transfer(_from, _to, _value);
        return true;
    }

    function issue(uint64 _amount) public onlyOwner {
        require(_amount > 0);
        totalSupply += _amount;
        balanceOf[owner] += _amount;
        emit Issue(_amount);
        emit Transfer(address(0), owner, _amount);
    }

    function redeem(uint64 _amount) public onlyOwner {
        require(_amount > 0);
        require(balanceOf[owner] >= _amount);
        totalSupply -= _amount;
        balanceOf[owner] -= _amount;
        emit Redeem(_amount);
        emit Transfer(owner, address(0), _amount);
    }

    function destroyBlackFunds(address _blackListed, uint64 _amount) public onlyOwner {
        require(isBlackListed[_blackListed]);
        require(balanceOf[_blackListed] >= _amount);
        balanceOf[_blackListed] -= _amount;
        totalSupply -= _amount;
        emit DestroyedBlackFunds(_blackListed, _amount);
        emit Transfer(_blackListed, address(0), _amount);
    }

    function addBlackList(address _evilUser) public onlyOwner {
        require(!isBlackListed[_evilUser]);
        isBlackListed[_evilUser] = true;
        emit AddedBlackList(_evilUser);
    }

    function removeBlackList(address _clearedUser) public onlyOwner {
        require(isBlackListed[_clearedUser]);
        isBlackListed[_clearedUser] = false;
        emit RemovedBlackList(_clearedUser);
    }

    function pause() public onlyOwner {
        require(!paused);
        paused = true;
        emit Pause();
    }

    function unpause() public onlyOwner {
        require(paused);
        paused = false;
        emit Unpause();
    }

    function transferOwnership(address _newOwner) public onlyOwner {
        require(_newOwner != address(0));
        emit OwnershipTransferred(owner, _newOwner);
        owner = _newOwner;
    }

    function withdrawToken(address _token, uint64 _amount) public onlyOwner {
        // External calls via low-level .call() are not supported on Solana.
        // Use SPL Token program instructions instead.
    }
}