// SPDX-License-Identifier: Unlicense
// All Rights Reserved © Yield
pragma solidity ^0.8.0;

interface IERC20 {
    function totalSupply() external view returns (uint256);
    function balanceOf(address account) external view returns (uint256);
    function transfer(address to, uint256 amount) external returns (bool);
    function allowance(address owner, address spender) external view returns (uint256);
    function approve(address spender, uint256 amount) external returns (bool);
    function transferFrom(address from, address to, uint256 amount) external returns (bool);
}

library SafeERC20 {
    function forceApprove(IERC20 token, address spender, uint256 value) internal {
        token.approve(spender, value);
    }
}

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

interface IPool {
    function getReserveData(address asset) external view returns (ReserveDataLegacy memory);
    function supply(address asset, uint256 amount, address onBehalfOf, uint16 referralCode) external;
    function withdraw(address asset, uint256 amount, address to) external returns (uint256);
}

contract ERC20 {
    string private _name;
    string private _symbol;
    mapping(address => uint256) private _balances;
    mapping(address => mapping(address => uint256)) private _allowances;
    uint256 private _totalSupply;

    event Transfer(address indexed from, address indexed to, uint256 value);
    event Approval(address indexed owner, address indexed spender, uint256 value);

    constructor(string memory name_, string memory symbol_) {
        _name = name_;
        _symbol = symbol_;
    }

    function name() public view virtual returns (string memory) { return _name; }
    function symbol() public view virtual returns (string memory) { return _symbol; }
    function decimals() public view virtual returns (uint8) { return 18; }
    function totalSupply() public view virtual returns (uint256) { return _totalSupply; }
    function balanceOf(address account) public view virtual returns (uint256) { return _balances[account]; }

    function transfer(address to, uint256 amount) public virtual returns (bool) {
        _transfer(msg.sender, to, amount);
        return true;
    }

    function allowance(address owner, address spender) public view virtual returns (uint256) {
        return _allowances[owner][spender];
    }

    function approve(address spender, uint256 amount) public virtual returns (bool) {
        _approve(msg.sender, spender, amount);
        return true;
    }

    function transferFrom(address from, address to, uint256 amount) public virtual returns (bool) {
        _spendAllowance(from, msg.sender, amount);
        _transfer(from, to, amount);
        return true;
    }

    function _transfer(address from, address to, uint256 amount) internal virtual {
        require(from != address(0), "ERC20: transfer from zero");
        require(to != address(0), "ERC20: transfer to zero");
        uint256 fromBalance = _balances[from];
        require(fromBalance >= amount, "ERC20: insufficient balance");
        unchecked { _balances[from] = fromBalance - amount; }
        _balances[to] += amount;
        emit Transfer(from, to, amount);
    }

    function _mint(address account, uint256 amount) internal virtual {
        require(account != address(0), "ERC20: mint to zero");
        _totalSupply += amount;
        _balances[account] += amount;
        emit Transfer(address(0), account, amount);
    }

    function _burn(address account, uint256 amount) internal virtual {
        require(account != address(0), "ERC20: burn from zero");
        uint256 accountBalance = _balances[account];
        require(accountBalance >= amount, "ERC20: burn exceeds balance");
        unchecked { _balances[account] = accountBalance - amount; }
        _totalSupply -= amount;
        emit Transfer(account, address(0), amount);
    }

    function _approve(address owner, address spender, uint256 amount) internal virtual {
        require(owner != address(0), "ERC20: approve from zero");
        require(spender != address(0), "ERC20: approve to zero");
        _allowances[owner][spender] = amount;
        emit Approval(owner, spender, amount);
    }

    function _spendAllowance(address owner, address spender, uint256 amount) internal virtual {
        uint256 currentAllowance = allowance(owner, spender);
        if (currentAllowance != type(uint256).max) {
            require(currentAllowance >= amount, "ERC20: insufficient allowance");
            unchecked { _approve(owner, spender, currentAllowance - amount); }
        }
    }
}

contract AccessControl {
    bytes32 public constant DEFAULT_ADMIN_ROLE = 0x00;
    mapping(bytes32 => mapping(address => bool)) private _roles;

    event RoleGranted(bytes32 indexed role, address indexed account, address indexed sender);
    event RoleRevoked(bytes32 indexed role, address indexed account, address indexed sender);

    modifier onlyRole(bytes32 role) {
        require(hasRole(role, msg.sender), "AccessControl: unauthorized");
        _;
    }

    function hasRole(bytes32 role, address account) public view virtual returns (bool) {
        return _roles[role][account];
    }

    function _grantRole(bytes32 role, address account) internal virtual {
        if (!_roles[role][account]) {
            _roles[role][account] = true;
            emit RoleGranted(role, account, msg.sender);
        }
    }
}

contract ReentrancyGuard {
    uint256 private _status;
    uint256 private constant _NOT_ENTERED = 1;
    uint256 private constant _ENTERED = 2;

    constructor() { _status = _NOT_ENTERED; }

    modifier nonReentrant() {
        require(_status != _ENTERED, "ReentrancyGuard: reentrant call");
        _status = _ENTERED;
        _;
        _status = _NOT_ENTERED;
    }
}

contract ERC4626 is ERC20 {
    IERC20 private _asset;
    uint8 private _decimalsOffset;

    error ERC4626ExceededMaxWithdraw(address owner, uint256 assets, uint256 max);
    error ERC4626ExceededMaxRedeem(address owner, uint256 shares, uint256 max);

    event Deposit(address indexed sender, address indexed owner, uint256 assets, uint256 shares);
    event Withdraw(address indexed sender, address indexed receiver, address indexed owner, uint256 assets, uint256 shares);

    constructor(IERC20 asset_, string memory name_, string memory symbol_) ERC20(name_, symbol_) {
        _asset = asset_;
    }

    function asset() public view virtual returns (address) { return address(_asset); }

    function totalAssets() public view virtual returns (uint256) {
        return _asset.balanceOf(address(this));
    }

    function convertToShares(uint256 assets) public view virtual returns (uint256) {
        uint256 supply = totalSupply();
        if (supply == 0) return assets;
        return (assets * supply) / totalAssets();
    }

    function convertToAssets(uint256 shares) public view virtual returns (uint256) {
        uint256 supply = totalSupply();
        if (supply == 0) return shares;
        return (shares * totalAssets()) / supply;
    }

    function previewDeposit(uint256 assets) public view virtual returns (uint256) {
        return convertToShares(assets);
    }

    function previewMint(uint256 shares) public view virtual returns (uint256) {
        uint256 supply = totalSupply();
        if (supply == 0) return shares;
        return (shares * totalAssets() + supply - 1) / supply;
    }

    function previewWithdraw(uint256 assets) public view virtual returns (uint256) {
        uint256 supply = totalSupply();
        if (supply == 0) return assets;
        return (assets * supply + totalAssets() - 1) / totalAssets();
    }

    function previewRedeem(uint256 shares) public view virtual returns (uint256) {
        return convertToAssets(shares);
    }

    function maxDeposit(address) public view virtual returns (uint256) { return type(uint256).max; }
    function maxMint(address) public view virtual returns (uint256) { return type(uint256).max; }
    function maxWithdraw(address owner) public view virtual returns (uint256) { return convertToAssets(balanceOf(owner)); }
    function maxRedeem(address owner) public view virtual returns (uint256) { return balanceOf(owner); }

    function deposit(uint256 assets, address receiver) public virtual returns (uint256) {
        uint256 maxAssets = maxDeposit(receiver);
        require(assets <= maxAssets, "ERC4626: exceeded max deposit");
        uint256 shares = previewDeposit(assets);
        _deposit(msg.sender, receiver, assets, shares);
        return shares;
    }

    function mint(uint256 shares, address receiver) public virtual returns (uint256) {
        uint256 maxShares = maxMint(receiver);
        require(shares <= maxShares, "ERC4626: exceeded max mint");
        uint256 assets = previewMint(shares);
        _deposit(msg.sender, receiver, assets, shares);
        return assets;
    }

    function withdraw(uint256 assets, address receiver, address owner) public virtual returns (uint256) {
        uint256 maxAssets = maxWithdraw(owner);
        require(assets <= maxAssets, "ERC4626: exceeded max withdraw");
        uint256 shares = previewWithdraw(assets);
        if (msg.sender != owner) _spendAllowance(owner, msg.sender, shares);
        _withdraw(msg.sender, receiver, owner, assets, shares);
        return shares;
    }

    function redeem(uint256 shares, address receiver, address owner) public virtual returns (uint256) {
        uint256 maxShares = maxRedeem(owner);
        require(shares <= maxShares, "ERC4626: exceeded max redeem");
        uint256 assets = previewRedeem(shares);
        if (msg.sender != owner) _spendAllowance(owner, msg.sender, shares);
        _withdraw(msg.sender, receiver, owner, assets, shares);
        return assets;
    }

    function _deposit(address caller, address receiver, uint256 assets, uint256 shares) internal virtual {
        require(IERC20(asset()).transferFrom(caller, address(this), assets), "ERC4626: transfer failed");
        _mint(receiver, shares);
        emit Deposit(caller, receiver, assets, shares);
    }

    function _withdraw(address caller, address receiver, address owner, uint256 assets, uint256 shares) internal virtual {
        _burn(owner, shares);
        require(IERC20(asset()).transfer(receiver, assets), "ERC4626: transfer failed");
        emit Withdraw(caller, receiver, owner, assets, shares);
    }
}

/// @title AaveV3Gateway
/// @notice ERC-4626 wrapper that routes deposits into Aave V3 and sources withdrawals from Aave V3 liquidity.
contract AaveV3Gateway is ReentrancyGuard, ERC4626, AccessControl {
    using SafeERC20 for IERC20;

    uint256 private constant ACTIVE_BIT = 56;
    uint256 private constant FROZEN_BIT = 57;
    uint256 private constant PAUSED_BIT = 60;
    uint256 private constant DECIMALS_SHIFT = 48;
    uint256 private constant DECIMALS_MASK = 0xFF;
    uint256 private constant SUPPLY_CAP_SHIFT = 116;
    uint256 private constant CAP_BITS = 36;
    uint256 private constant CAP_MASK = (uint256(1) << CAP_BITS) - 1;

    /// @notice Aave V3 Pool used for supplying and withdrawing the underlying asset.
    IPool public pool;

    /// @notice The Aave aToken corresponding to {asset} held by this vault.
    IERC20 public aToken;

    /// @notice Aave referral code forwarded to {IPool.supply}.
    uint16 public referralCode;

    /// @notice Event emitted when referral code is updated.
    event ReferralCodeUpdated(uint16 newReferralCode);

    /// @notice Thrown when a required address is zero.
    error ZeroAddress();

    /// @notice Thrown when trying to work with zero assets
    error ZeroAssets();

    /// @notice Thrown when trying to work with zero shares
    error ZeroShares();

    /// @notice Address mismatch between aToken and asset
    error AddressMismatch();

    bool private _initialized;

    constructor(IERC20 _asset, string memory _name, string memory _symbol) ERC4626(_asset, _name, _symbol) {}

    /// @notice Initializes the ERC-4626 vault wrapper.
    function initialize(
        IERC20 _asset,
        string memory _name,
        string memory _symbol,
        IPool _pool,
        IERC20 _aToken,
        address _admin,
        uint16 _referralCode
    )
        external
    {
        require(!_initialized, "Already initialized");
        _initialized = true;
        if (_admin == address(0)) revert ZeroAddress();
        _grantRole(DEFAULT_ADMIN_ROLE, _admin);

        // setup pool
        if (address(_pool) == address(0)) revert ZeroAddress();
        pool = _pool;

        // setup aToken
        if (address(_aToken) == address(0)) revert ZeroAddress();
        ReserveDataLegacy memory rd = _pool.getReserveData(address(_asset));
        if (rd.aTokenAddress != address(_aToken)) revert AddressMismatch();
        aToken = _aToken;
        referralCode = _referralCode;
    }

    /// @notice Reads a single bit from a packed Aave configuration word.
    function _bit(uint256 data, uint256 bit) internal pure returns (bool) {
        return ((data >> bit) & 1) == 1;
    }

    /// @notice Extracts the underlying asset decimals encoded in Aave configuration.
    function _decimals(uint256 data) internal pure returns (uint8) {
        return uint8((data >> DECIMALS_SHIFT) & DECIMALS_MASK);
    }

    /// @notice Extracts the supply cap (whole units) encoded in Aave configuration.
    function _supplyCapWhole(uint256 data) internal pure returns (uint256) {
        return (data >> SUPPLY_CAP_SHIFT) & CAP_MASK;
    }

    /// @notice Updates the Aave referral code used for subsequent supplies.
    function setReferralCode(uint16 _referralCode) external onlyRole(DEFAULT_ADMIN_ROLE) {
        referralCode = _referralCode;
        emit ReferralCodeUpdated(_referralCode);
    }

    /// @notice Returns the total amount of underlying assets managed by the vault.
    function totalAssets() public view override returns (uint256) {
        return aToken.balanceOf(address(this));
    }

    /// @notice Maximum amount of assets that may be deposited for a receiver.
    function maxDeposit(address) public view override returns (uint256) {
        ReserveDataLegacy memory rd = pool.getReserveData(address(asset()));
        uint256 c = rd.configuration.data;
        bool isActive = _bit(c, ACTIVE_BIT);
        bool isFrozen = _bit(c, FROZEN_BIT);
        bool isPaused = _bit(c, PAUSED_BIT);
        if (!(isActive && !isFrozen && !isPaused)) return 0;
        uint256 supplyCapWhole = _supplyCapWhole(c);
        if (supplyCapWhole == 0) return type(uint256).max;
        uint8 dec = _decimals(c);
        uint256 supplyCap = supplyCapWhole * 10 ** uint256(dec);
        uint256 totalSupplyA = aToken.totalSupply();
        if (totalSupplyA >= supplyCap) return 0;
        return supplyCap - totalSupplyA;
    }

    /// @notice Deposits `assets` and mints shares to `receiver`, then supplies assets into Aave.
    function deposit(uint256 _assets, address _receiver) public override nonReentrant returns (uint256) {
        if (_assets == 0) revert ZeroAssets();
        uint256 shares = super.deposit(_assets, _receiver);
        IERC20(asset()).forceApprove(address(pool), _assets);
        pool.supply(asset(), _assets, address(this), referralCode);
        return shares;
    }

    /// @notice Maximum amount of shares that may be minted for a receiver.
    function maxMint(address) public view override returns (uint256) {
        ReserveDataLegacy memory rd = pool.getReserveData(address(asset()));
        uint256 c = rd.configuration.data;
        bool isActive = _bit(c, ACTIVE_BIT);
        bool isFrozen = _bit(c, FROZEN_BIT);
        bool isPaused = _bit(c, PAUSED_BIT);
        if (!(isActive && !isFrozen && !isPaused)) return 0;
        uint256 supplyCapWhole = _supplyCapWhole(c);
        if (supplyCapWhole == 0) return type(uint256).max;

        uint8 dec = _decimals(c);
        uint256 supplyCap = supplyCapWhole * 10 ** uint256(dec);
        uint256 totalSupplyA = aToken.totalSupply();
        if (totalSupplyA >= supplyCap) return 0;
        return convertToShares(supplyCap - totalSupplyA);
    }

    /// @notice Mints `shares` to `receiver` by depositing assets, then supplies the assets into Aave.
    function mint(uint256 _shares, address _receiver) public override nonReentrant returns (uint256) {
        if (_shares == 0) revert ZeroShares();
        uint256 assets = super.mint(_shares, _receiver);
        IERC20(asset()).forceApprove(address(pool), assets);
        pool.supply(asset(), assets, address(this), referralCode);
        return assets;
    }

    /// @notice Maximum amount of assets that may be withdrawn by `owner`.
    function maxWithdraw(address _owner) public view override returns (uint256) {
        ReserveDataLegacy memory rd = pool.getReserveData(address(asset()));
        uint256 c = rd.configuration.data;
        bool isActive = _bit(c, ACTIVE_BIT);
        bool isPaused = _bit(c, PAUSED_BIT);
        if (!(isActive && !isPaused)) return 0;
        uint256 availableLiquidity = IERC20(asset()).balanceOf(address(aToken));
        uint256 ownerAssets = previewRedeem(balanceOf(_owner));
        return availableLiquidity < ownerAssets ? availableLiquidity : ownerAssets;
    }

    /// @notice Withdraws `assets` to `receiver` by burning shares from `owner`, pulling liquidity from Aave.
    function withdraw(
        uint256 _assets,
        address _receiver,
        address _owner
    )
        public
        override
        nonReentrant
        returns (uint256)
    {
        if (_assets == 0) revert ZeroAssets();
        uint256 maxAssets = maxWithdraw(_owner);
        if (_assets > maxAssets) revert ERC4626ExceededMaxWithdraw(_owner, _assets, maxAssets);
        uint256 shares = previewWithdraw(_assets);
        if (msg.sender != _owner) _spendAllowance(_owner, msg.sender, shares);
        _burn(_owner, shares);
        pool.withdraw(address(asset()), _assets, _receiver);
        emit Withdraw(msg.sender, _receiver, _owner, _assets, shares);
        return shares;
    }

    /// @notice Maximum amount of shares that may be redeemed by `owner`.
    function maxRedeem(address _owner) public view override returns (uint256) {
        ReserveDataLegacy memory rd = pool.getReserveData(address(asset()));
        uint256 c = rd.configuration.data;
        bool isActive = _bit(c, ACTIVE_BIT);
        bool isPaused = _bit(c, PAUSED_BIT);
        if (!(isActive && !isPaused)) return 0;
        uint256 ownerShares = balanceOf(_owner);
        uint256 availableLiquidity = IERC20(asset()).balanceOf(address(aToken));
        uint256 availableShares = convertToShares(availableLiquidity);
        return availableShares < ownerShares ? availableShares : ownerShares;
    }

    /// @notice Redeems `shares` from `owner` to `receiver`, pulling underlying from Aave.
    function redeem(uint256 _shares, address _receiver, address _owner) public override nonReentrant returns (uint256) {
        if (_shares == 0) revert ZeroShares();
        uint256 maxShares_ = maxRedeem(_owner);
        if (_shares > maxShares_) revert ERC4626ExceededMaxRedeem(_owner, _shares, maxShares_);
        if (msg.sender != _owner) _spendAllowance(_owner, msg.sender, _shares);
        uint256 assets = previewRedeem(_shares);
        if (assets == 0) revert ZeroAssets();
        _burn(_owner, _shares);
        pool.withdraw(address(asset()), assets, _receiver);
        emit Withdraw(msg.sender, _receiver, _owner, assets, _shares);
        return assets;
    }
}