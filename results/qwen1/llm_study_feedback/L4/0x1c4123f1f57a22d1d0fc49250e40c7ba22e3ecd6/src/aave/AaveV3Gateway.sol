// SPDX-License-Identifier: Unlicense
// All Rights Reserved © Yield
pragma solidity ^0.8.0;

interface IERC20 {
    function balanceOf(address account) external view returns (uint256);
    function totalSupply() external view returns (uint256);
    function transferFrom(address from, address to, uint256 amount) external returns (bool);
    function approve(address spender, uint256 value) external returns (bool);
}

interface IPool {
    function getReserveData(address asset) external view returns (AaveV3Gateway.ReserveDataLegacy memory);
    function supply(address asset, uint256 amount, address onBehalfOf, uint16 referralCode) external;
    function withdraw(address asset, uint256 amount, address to) external returns (uint256);
}

@program_id("AaveV3Gateway111111111111111111111111111111")
contract AaveV3Gateway {
    string private _name;
    string private _symbol;
    mapping(address => uint256) private _balances;
    mapping(address => mapping(address => uint256)) private _allowances;
    uint256 private _totalSupply;

    bytes32 public constant DEFAULT_ADMIN_ROLE = 0x00;
    mapping(bytes32 => mapping(address => bool)) private _roles;

    uint256 private _status;
    uint256 private constant _NOT_ENTERED = 1;
    uint256 private constant _ENTERED = 2;

    address private _asset;
    uint8 private _underlyingDecimals;

    uint256 private constant ACTIVE_BIT = 56;
    uint256 private constant FROZEN_BIT = 57;
    uint256 private constant PAUSED_BIT = 60;
    uint256 private constant DECIMALS_SHIFT = 48;
    uint256 private constant DECIMALS_MASK = 0xFF;
    uint256 private constant SUPPLY_CAP_SHIFT = 116;
    uint256 private constant CAP_BITS = 36;
    uint256 private constant CAP_MASK = (uint256(1) << CAP_BITS) - 1;

    address public pool;
    address public aToken;
    uint16 public referralCode;
    bool private _initialized;

    event Transfer(address indexed from, address indexed to, uint256 value);
    event Approval(address indexed owner, address indexed spender, uint256 value);
    event RoleGranted(bytes32 indexed role, address indexed account, address indexed sender);
    event RoleRevoked(bytes32 indexed role, address indexed account, address indexed sender);
    event Deposit(address indexed sender, address indexed owner, uint256 assets, uint256 shares);
    event Withdraw(address indexed sender, address indexed receiver, address indexed owner, uint256 assets, uint256 shares);
    event ReferralCodeUpdated(uint16 newReferralCode);

    struct ReserveConfigurationMap {
        uint256 data;
    }

    struct ReserveDataLegacy {
        ReserveConfigurationMap configuration;
        uint128 liquidityIndex;
        uint128 currentLiquidityRate;
        uint128 variableBorrowIndex;
        uint128 currentVariableBorrowRate;
        uint128 currentStableBorrowRate;
        uint40 lastUpdateTimestamp;
        uint16 id;
        address aTokenAddress;
        address stableDebtTokenAddress;
        address variableDebtTokenAddress;
        address interestRateStrategyAddress;
        uint128 accruedToTreasury;
        uint128 unbacked;
        uint128 isolationModeTotalDebt;
    }

    modifier onlyRole(bytes32 role) {
        require(hasRole(role, tx.accounts[0].key), "AccessControl: unauthorized");
        _;
    }

    modifier nonReentrant() {
        require(_status != _ENTERED, "ReentrancyGuard: reentrant call");
        _status = _ENTERED;
        _;
        _status = _NOT_ENTERED;
    }

    modifier initializer() {
        require(!_initialized, "Already initialized");
        _initialized = true;
        _;
    }

    constructor(address asset_) {
        _name = "";
        _symbol = "";
        _asset = asset_;
        _underlyingDecimals = 18;
        _status = _NOT_ENTERED;
    }

    function name() public view returns (string memory) { return _name; }
    function symbol() public view returns (string memory) { return _symbol; }
    function decimals() public view returns (uint8) { return 18; }
    function totalSupply() public view returns (uint256) { return _totalSupply; }
    function balanceOf(address account) public view returns (uint256) { return _balances[account]; }
    function asset() public view returns (address) { return _asset; }

    function allowance(address owner, address spender) public view returns (uint256) {
        return _allowances[owner][spender];
    }

    function transfer(address to, uint256 amount) public returns (bool) {
        _transfer(tx.accounts[0].key, to, amount);
        return true;
    }

    function approve(address spender, uint256 amount) public returns (bool) {
        _approve(tx.accounts[0].key, spender, amount);
        return true;
    }

    function transferFrom(address from, address to, uint256 amount) public returns (bool) {
        _spendAllowance(from, tx.accounts[0].key, amount);
        _transfer(from, to, amount);
        return true;
    }

    function hasRole(bytes32 role, address account) public view returns (bool) {
        return _roles[role][account];
    }

    function _grantRole(bytes32 role, address account) internal {
        if (!hasRole(role, account)) {
            _roles[role][account] = true;
            emit RoleGranted(role, account, tx.accounts[0].key);
        }
    }

    function _transfer(address from, address to, uint256 amount) internal {
        require(from != address(0), "ERC20: transfer from zero");
        require(to != address(0), "ERC20: transfer to zero");
        uint256 fromBalance = _balances[from];
        require(fromBalance >= amount, "ERC20: insufficient balance");
        unchecked { _balances[from] = fromBalance - amount; }
        _balances[to] += amount;
        emit Transfer(from, to, amount);
    }

    function _mint(address account, uint256 amount) internal {
        require(account != address(0), "ERC20: mint to zero");
        _totalSupply += amount;
        _balances[account] += amount;
        emit Transfer(address(0), account, amount);
    }

    function _burn(address account, uint256 amount) internal {
        require(account != address(0), "ERC20: burn from zero");
        uint256 accountBalance = _balances[account];
        require(accountBalance >= amount, "ERC20: burn exceeds balance");
        unchecked { _balances[account] = accountBalance - amount; }
        _totalSupply -= amount;
        emit Transfer(account, address(0), amount);
    }

    function _approve(address owner, address spender, uint256 amount) internal {
        require(owner != address(0), "ERC20: approve from zero");
        require(spender != address(0), "ERC20: approve to zero");
        _allowances[owner][spender] = amount;
        emit Approval(owner, spender, amount);
    }

    function _spendAllowance(address owner, address spender, uint256 amount) internal {
        uint256 currentAllowance = allowance(owner, spender);
        if (currentAllowance != type(uint256).max) {
            require(currentAllowance >= amount, "ERC20: insufficient allowance");
            unchecked { _approve(owner, spender, currentAllowance - amount); }
        }
    }

    function totalAssets() public view returns (uint256) {
        return _erc20BalanceOf(aToken, address(this));
    }

    function convertToShares(uint256 assets) public view returns (uint256) {
        uint256 supply = totalSupply();
        if (supply == 0) return assets;
        return (assets * supply) / totalAssets();
    }

    function convertToAssets(uint256 shares) public view returns (uint256) {
        uint256 supply = totalSupply();
        if (supply == 0) return shares;
        return (shares * totalAssets()) / supply;
    }

    function previewDeposit(uint256 assets) public view returns (uint256) {
        return convertToShares(assets);
    }

    function previewMint(uint256 shares) public view returns (uint256) {
        uint256 supply = totalSupply();
        if (supply == 0) return shares;
        return (shares * totalAssets() + supply - 1) / supply;
    }

    function previewWithdraw(uint256 assets) public view returns (uint256) {
        uint256 supply = totalSupply();
        if (supply == 0) return assets;
        return (assets * supply + totalAssets() - 1) / totalAssets();
    }

    function previewRedeem(uint256 shares) public view returns (uint256) {
        return convertToAssets(shares);
    }

    function maxDeposit(address) external view returns (uint256) {
        ReserveDataLegacy memory rd = _getReserveData(pool, asset());
        uint256 c = rd.configuration.data;
        bool isActive = _bit(c, ACTIVE_BIT);
        bool isFrozen = _bit(c, FROZEN_BIT);
        bool isPaused = _bit(c, PAUSED_BIT);
        if (!(isActive && !isFrozen && !isPaused)) return 0;
        uint256 supplyCapWhole = _supplyCapWhole(c);
        if (supplyCapWhole == 0) return type(uint256).max;
        uint8 dec = _decimals(c);
        uint256 supplyCap = supplyCapWhole * 10 ** uint256(dec);
        uint256 ts = _erc20TotalSupply(aToken);
        if (ts >= supplyCap) return 0;
        return supplyCap - ts;
    }

    function maxMint(address) external view returns (uint256) {
        ReserveDataLegacy memory rd = _getReserveData(pool, asset());
        uint256 c = rd.configuration.data;
        bool isActive = _bit(c, ACTIVE_BIT);
        bool isFrozen = _bit(c, FROZEN_BIT);
        bool isPaused = _bit(c, PAUSED_BIT);
        if (!(isActive && !isFrozen && !isPaused)) return 0;
        uint256 supplyCapWhole = _supplyCapWhole(c);
        if (supplyCapWhole == 0) return type(uint256).max;
        uint8 dec = _decimals(c);
        uint256 supplyCap = supplyCapWhole * 10 ** uint256(dec);
        uint256 ts = _erc20TotalSupply(aToken);
        if (ts >= supplyCap) return 0;
        return convertToShares(supplyCap - ts);
    }

    function maxWithdraw(address _owner) external view returns (uint256) {
        ReserveDataLegacy memory rd = _getReserveData(pool, asset());
        uint256 c = rd.configuration.data;
        bool isActive = _bit(c, ACTIVE_BIT);
        bool isPaused = _bit(c, PAUSED_BIT);
        if (!(isActive && !isPaused)) return 0;
        uint256 availableLiquidity = _erc20BalanceOf(asset(), aToken);
        uint256 ownerAssets = previewRedeem(balanceOf(_owner));
        return availableLiquidity < ownerAssets ? availableLiquidity : ownerAssets;
    }

    function maxRedeem(address _owner) external view returns (uint256) {
        ReserveDataLegacy memory rd = _getReserveData(pool, asset());
        uint256 c = rd.configuration.data;
        bool isActive = _bit(c, ACTIVE_BIT);
        bool isPaused = _bit(c, PAUSED_BIT);
        if (!(isActive && !isPaused)) return 0;
        uint256 ownerShares = balanceOf(_owner);
        uint256 availableLiquidity = _erc20BalanceOf(asset(), aToken);
        uint256 availableShares = convertToShares(availableLiquidity);
        return availableShares < ownerShares ? availableShares : ownerShares;
    }

    function deposit(uint256 _assets, address _receiver) external nonReentrant returns (uint256) {
        require(_assets > 0, "ZeroAssets");
        uint256 maxAssets = this.maxDeposit{accounts: tx.accounts}(_receiver);
        require(_assets <= maxAssets, "ERC4626: exceeded max deposit");
        uint256 shares = previewDeposit(_assets);
        _deposit(tx.accounts[0].key, _receiver, _assets, shares);
        _forceApprove(asset(), pool, _assets);
        _poolSupply(pool, asset(), _assets, address(this), referralCode);
        return shares;
    }

    function mint(uint256 _shares, address _receiver) external nonReentrant returns (uint256) {
        require(_shares > 0, "ZeroShares");
        uint256 maxShares = this.maxMint{accounts: tx.accounts}(_receiver);
        require(_shares <= maxShares, "ERC4626: exceeded max mint");
        uint256 assets = previewMint(_shares);
        _deposit(tx.accounts[0].key, _receiver, assets, _shares);
        _forceApprove(asset(), pool, assets);
        _poolSupply(pool, asset(), assets, address(this), referralCode);
        return assets;
    }

    function withdraw(uint256 _assets, address _receiver, address _owner) external nonReentrant returns (uint256) {
        require(_assets > 0, "ZeroAssets");
        uint256 maxAssets = this.maxWithdraw{accounts: tx.accounts}(_owner);
        require(_assets <= maxAssets, "ERC4626: exceeded max withdraw");
        uint256 shares = previewWithdraw(_assets);
        if (tx.accounts[0].key != _owner) _spendAllowance(_owner, tx.accounts[0].key, shares);
        _burn(_owner, shares);
        _poolWithdraw(pool, asset(), _assets, _receiver);
        emit Withdraw(tx.accounts[0].key, _receiver, _owner, _assets, shares);
        return shares;
    }

    function redeem(uint256 _shares, address _receiver, address _owner) external nonReentrant returns (uint256) {
        require(_shares > 0, "ZeroShares");
        uint256 maxShares_ = this.maxRedeem{accounts: tx.accounts}(_owner);
        require(_shares <= maxShares_, "ERC4626: exceeded max redeem");
        if (tx.accounts[0].key != _owner) _spendAllowance(_owner, tx.accounts[0].key, _shares);
        uint256 assets = previewRedeem(_shares);
        require(assets > 0, "ZeroAssets");
        _burn(_owner, _shares);
        _poolWithdraw(pool, asset(), assets, _receiver);
        emit Withdraw(tx.accounts[0].key, _receiver, _owner, assets, _shares);
        return assets;
    }

    function _deposit(address caller, address receiver, uint256 assets, uint256 shares) internal {
        require(_erc20TransferFrom(asset(), caller, address(this), assets), "ERC4626: transfer failed");
        _mint(receiver, shares);
        emit Deposit(caller, receiver, assets, shares);
    }

    function initialize(
        string memory name_,
        string memory symbol_,
        address _pool,
        address _aToken,
        address _admin,
        uint16 _referralCode
    ) external initializer {
        require(_admin != address(0), "ZeroAddress");
        _name = name_;
        _symbol = symbol_;
        _grantRole(DEFAULT_ADMIN_ROLE, _admin);
        require(_pool != address(0), "ZeroAddress");
        pool = _pool;
        require(_aToken != address(0), "ZeroAddress");
        ReserveDataLegacy memory rd = _getReserveData(_pool, asset());
        require(rd.aTokenAddress == _aToken, "AddressMismatch");
        aToken = _aToken;
        referralCode = _referralCode;
    }

    function setReferralCode(uint16 _referralCode) external onlyRole(DEFAULT_ADMIN_ROLE) {
        referralCode = _referralCode;
        emit ReferralCodeUpdated(_referralCode);
    }

    function _bit(uint256 data, uint256 bit) internal pure returns (bool) {
        return ((data >> bit) & 1) == 1;
    }

    function _decimals(uint256 data) internal pure returns (uint8) {
        return uint8((data >> DECIMALS_SHIFT) & DECIMALS_MASK);
    }

    function _supplyCapWhole(uint256 data) internal pure returns (uint256) {
        return (data >> SUPPLY_CAP_SHIFT) & CAP_MASK;
    }

    function _erc20BalanceOf(address token, address account) internal view returns (uint256) {
        return IERC20(token).balanceOf{accounts: tx.accounts}(account);
    }

    function _erc20TotalSupply(address token) internal view returns (uint256) {
        return IERC20(token).totalSupply{accounts: tx.accounts}();
    }

    function _erc20TransferFrom(address token, address from, address to, uint256 amount) internal returns (bool) {
        return IERC20(token).transferFrom{accounts: tx.accounts}(from, to, amount);
    }

    function _forceApprove(address token, address spender, uint256 value) internal {
        IERC20(token).approve{accounts: tx.accounts}(spender, value);
    }

    function _getReserveData(address _pool, address _asset) internal view returns (ReserveDataLegacy memory) {
        return IPool(_pool).getReserveData{accounts: tx.accounts}(_asset);
    }

    function _poolSupply(address _pool, address _asset, uint256 amount, address onBehalfOf, uint16 refCode) internal {
        IPool(_pool).supply{accounts: tx.accounts}(_asset, amount, onBehalfOf, refCode);
    }

    function _poolWithdraw(address _pool, address _asset, uint256 amount, address to) internal returns (uint256) {
        return IPool(_pool).withdraw{accounts: tx.accounts}(_asset, amount, to);
    }
}