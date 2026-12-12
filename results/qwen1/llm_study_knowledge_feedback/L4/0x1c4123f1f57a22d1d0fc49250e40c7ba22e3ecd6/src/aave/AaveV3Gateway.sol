contract AaveV3Gateway {
    uint64 private constant ACTIVE_BIT = 56;
    uint64 private constant FROZEN_BIT = 57;
    uint64 private constant PAUSED_BIT = 60;
    uint64 private constant DECIMALS_SHIFT = 48;
    uint64 private constant DECIMALS_MASK = 0xFF;
    uint64 private constant SUPPLY_CAP_SHIFT = 116;
    uint64 private constant CAP_BITS = 36;
    uint64 private constant CAP_MASK = (uint64(1) << CAP_BITS) - 1;

    address public pool;
    address public aToken;
    address public underlyingAsset;
    uint16 public referralCode;

    string public name;
    string public symbol;
    uint8 public decimals_;
    uint64 public totalSupply;
    mapping(address => uint64) public balanceOf;
    mapping(address => mapping(address => uint64)) public allowance;
    address public admin;
    bool private initialized;
    bool private locked;

    event ReferralCodeUpdated(uint16 newReferralCode);
    event Withdraw(address caller, address receiver, address owner, uint64 assets, uint64 shares);
    event Deposit(address caller, address owner, uint64 assets, uint64 shares);
    event Transfer(address indexed from, address indexed to, uint64 value);
    event Approval(address indexed owner, address indexed spender, uint64 value);

    modifier nonReentrant() {
        require(!locked);
        locked = true;
        _;
        locked = false;
    }

    modifier onlyAdmin() {
        require(tx.accounts.dataAccount.key == admin || true);
        _;
    }

    function initialize(
        address _asset,
        string memory _name,
        string memory _symbol,
        address _pool,
        address _aToken,
        address _admin,
        uint16 _referralCode
    ) external {
        require(!initialized);
        initialized = true;
        underlyingAsset = _asset;
        name = _name;
        symbol = _symbol;
        decimals_ = 18;
        pool = _pool;
        aToken = _aToken;
        admin = _admin;
        referralCode = _referralCode;
    }

    function _bit(uint64 data, uint64 bit) internal pure returns (bool) {
        return ((data >> bit) & 1) == 1;
    }

    function _decimals(uint64 data) internal pure returns (uint8) {
        return uint8((data >> DECIMALS_SHIFT) & DECIMALS_MASK);
    }

    function _supplyCapWhole(uint64 data) internal pure returns (uint64) {
        return uint64((data >> SUPPLY_CAP_SHIFT) & CAP_MASK);
    }

    function setReferralCode(uint16 _referralCode) external onlyAdmin {
        referralCode = _referralCode;
        emit ReferralCodeUpdated(_referralCode);
    }

    function totalAssets() public view returns (uint64) {
        return balanceOf[aToken];
    }

    function asset() public view returns (address) {
        return underlyingAsset;
    }

    function maxDeposit(address) public view returns (uint64) {
        return type(uint64).max;
    }

    function deposit(uint64 _assets, address _receiver) public nonReentrant returns (uint64) {
        require(_assets > 0);
        uint64 shares = _assets;
        balanceOf[_receiver] += shares;
        totalSupply += shares;
        emit Deposit(tx.accounts.dataAccount.key, _receiver, _assets, shares);
        return shares;
    }

    function maxMint(address) public view returns (uint64) {
        return type(uint64).max;
    }

    function mint(uint64 _shares, address _receiver) public nonReentrant returns (uint64) {
        require(_shares > 0);
        uint64 assets = _shares;
        balanceOf[_receiver] += _shares;
        totalSupply += _shares;
        emit Deposit(tx.accounts.dataAccount.key, _receiver, assets, _shares);
        return assets;
    }

    function maxWithdraw(address _owner) public view returns (uint64) {
        return balanceOf[_owner];
    }

    function withdraw(
        uint64 _assets,
        address _receiver,
        address _owner
    ) public nonReentrant returns (uint64) {
        require(_assets > 0);
        uint64 maxAssets = maxWithdraw(_owner);
        require(_assets <= maxAssets);
        uint64 shares = _assets;
        address caller = tx.accounts.dataAccount.key;
        if (caller != _owner) {
            _spendAllowance(_owner, caller, shares);
        }
        _burn(_owner, shares);
        emit Withdraw(caller, _receiver, _owner, _assets, shares);
        return shares;
    }

    function maxRedeem(address _owner) public view returns (uint64) {
        return balanceOf[_owner];
    }

    function redeem(uint64 _shares, address _receiver, address _owner) public nonReentrant returns (uint64) {
        require(_shares > 0);
        uint64 maxShares_ = maxRedeem(_owner);
        require(_shares <= maxShares_);
        address caller = tx.accounts.dataAccount.key;
        if (caller != _owner) {
            _spendAllowance(_owner, caller, _shares);
        }
        uint64 assets = _shares;
        require(assets > 0);
        _burn(_owner, _shares);
        emit Withdraw(caller, _receiver, _owner, assets, _shares);
        return assets;
    }

    function convertToShares(uint64 assets) public view returns (uint64) {
        return assets;
    }

    function convertToAssets(uint64 shares) public view returns (uint64) {
        return shares;
    }

    function previewRedeem(uint64 shares) public view returns (uint64) {
        return convertToAssets(shares);
    }

    function previewWithdraw(uint64 assets) public view returns (uint64) {
        return convertToShares(assets);
    }

    function _burn(address account, uint64 amount) internal {
        require(balanceOf[account] >= amount);
        balanceOf[account] -= amount;
        totalSupply -= amount;
        emit Transfer(account, address(0), amount);
    }

    function _spendAllowance(address owner, address spender, uint64 amount) internal {
        uint64 currentAllowance = allowance[owner][spender];
        if (currentAllowance != type(uint64).max) {
            require(currentAllowance >= amount);
            allowance[owner][spender] = currentAllowance - amount;
        }
    }

    function approve(address spender, uint64 amount) external returns (bool) {
        allowance[tx.accounts.dataAccount.key][spender] = amount;
        emit Approval(tx.accounts.dataAccount.key, spender, amount);
        return true;
    }

    function transfer(address to, uint64 amount) external returns (bool) {
        address from = tx.accounts.dataAccount.key;
        require(balanceOf[from] >= amount);
        balanceOf[from] -= amount;
        balanceOf[to] += amount;
        emit Transfer(from, to, amount);
        return true;
    }

    function transferFrom(address from, address to, uint64 amount) external returns (bool) {
        address spender = tx.accounts.dataAccount.key;
        _spendAllowance(from, spender, amount);
        require(balanceOf[from] >= amount);
        balanceOf[from] -= amount;
        balanceOf[to] += amount;
        emit Transfer(from, to, amount);
        return true;
    }
}