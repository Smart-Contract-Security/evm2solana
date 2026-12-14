// SPDX-License-Identifier: Unlicense
// All Rights Reserved © Yield

import "solana";

interface IPool {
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
        address aTokenAddress;
        address stableDebtTokenAddress;
        address variableDebtTokenAddress;
        address interestRateStrategyAddress;
        uint8 id;
    }
    
    function getReserveData(address asset) external view returns (ReserveDataLegacy memory);
    function supply(address asset, uint256 amount, address onBehalfOf, uint16 referralCode) external;
    function withdraw(address asset, uint256 amount, address to) external returns (uint256);
}

interface IERC4626 {
    event Deposit(address indexed sender, address indexed owner, uint256 assets, uint256 shares);
    event Withdraw(address indexed sender, address indexed receiver, address indexed owner, uint256 assets, uint256 shares);
    
    function asset() external view returns (address);
    function totalAssets() external view returns (uint256);
    function convertToShares(uint256 assets) external view returns (uint256);
    function convertToAssets(uint256 shares) external view returns (uint256);
    function maxDeposit(address receiver) external view returns (uint256);
    function previewDeposit(uint256 assets) external view returns (uint256);
    function deposit(uint256 assets, address receiver) external returns (uint256);
    function maxMint(address receiver) external view returns (uint256);
    function previewMint(uint256 shares) external view returns (uint256);
    function mint(uint256 shares, address receiver) external returns (uint256);
    function maxWithdraw(address owner) external view returns (uint256);
    function previewWithdraw(uint256 assets) external view returns (uint256);
    function withdraw(uint256 assets, address receiver, address owner) external returns (uint256);
    function maxRedeem(address owner) external view returns (uint256);
    function previewRedeem(uint256 shares) external view returns (uint256);
    function redeem(uint256 shares, address receiver, address owner) external returns (uint256);
}

abstract contract ERC4626 is IERC4626, Context, IERC20Metadata {
    using Math for uint256;
    
    address private _asset;
    uint8 private _decimals;
    
    constructor(address asset_) {
        _asset = asset_;
        _decimals = IERC20Metadata(asset_).decimals();
    }
    
    function asset() public view virtual returns (address) {
        return _asset;
    }
    
    function decimals() public view virtual override(IERC20Metadata) returns (uint8) {
        return _decimals;
    }
    
    function totalAssets() public view virtual override returns (uint256) {
        return IERC20(_asset).balanceOf(address(this));
    }
    
    function convertToShares(uint256 assets) public view virtual returns (uint256) {
        uint256 supply = totalSupply();
        return supply == 0 ? assets : assets.mulDiv(supply, totalAssets());
    }
    
    function convertToAssets(uint256 shares) public view virtual returns (uint256) {
        uint256 supply = totalSupply();
        return supply == 0 ? shares : shares.mulDiv(totalAssets(), supply);
    }
    
    function previewDeposit(uint256 assets) public view virtual returns (uint256) {
        return convertToShares(assets);
    }
    
    function previewMint(uint256 shares) public view virtual returns (uint256) {
        uint256 supply = totalSupply();
        return supply == 0 ? shares : shares.mulDiv(totalAssets(), supply);
    }
    
    function previewWithdraw(uint256 assets) public view virtual returns (uint256) {
        uint256 supply = totalSupply();
        return supply == 0 ? assets : assets.mulDiv(supply, totalAssets());
    }
    
    function previewRedeem(uint256 shares) public view virtual returns (uint256) {
        return convertToAssets(shares);
    }
    
    function maxDeposit(address) public view virtual returns (uint256) {
        return type(uint256).max;
    }
    
    function maxMint(address) public view virtual returns (uint256) {
        return type(uint256).max;
    }
    
    function maxWithdraw(address owner) public view virtual returns (uint256) {
        return convertToAssets(balanceOf(owner));
    }
    
    function maxRedeem(address owner) public view virtual returns (uint256) {
        return balanceOf(owner);
    }
    
    function deposit(uint256 assets, address receiver) public virtual returns (uint256) {
        uint256 shares = previewDeposit(assets);
        _deposit(_msgSender(), receiver, assets, shares);
        return shares;
    }
    
    function mint(uint256 shares, address receiver) public virtual returns (uint256) {
        uint256 assets = previewMint(shares);
        _deposit(_msgSender(), receiver, assets, shares);
        return assets;
    }
    
    function withdraw(uint256 assets, address receiver, address owner) public virtual returns (uint256) {
        uint256 shares = previewWithdraw(assets);
        if (_msgSender() != owner) {
            _spendAllowance(owner, _msgSender(), shares);
        }
        _withdraw(owner, receiver, owner, assets, shares);
        return shares;
    }
    
    function redeem(uint256 shares, address receiver, address owner) public virtual returns (uint256) {
        uint256 assets = previewRedeem(shares);
        if (_msgSender() != owner) {
            _spendAllowance(owner, _msgSender(), shares);
        }
        _withdraw(owner, receiver, owner, assets, shares);
        return assets;
    }
    
    function _deposit(address caller, address receiver, uint256 assets, uint256 shares) internal virtual {
        SafeERC20.safeTransferFrom(IERC20(_asset), caller, address(this), assets);
        _mint(receiver, shares);
        emit Deposit(caller, receiver, assets, shares);
    }
    
    function _withdraw(address caller, address receiver, address owner, uint256 assets, uint256 shares) internal virtual {
        _burn(owner, shares);
        SafeERC20.safeTransfer(IERC20(_asset), receiver, assets);
        emit Withdraw(caller, receiver, owner, assets, shares);
    }
    
    function _spendAllowance(address owner, address spender, uint256 amount) internal virtual {
        uint256 currentAllowance = allowance(owner, spender);
        if (currentAllowance != type(uint256).max) {
            if (currentAllowance < amount) {
                revert("ERC20: insufficient allowance");
            }
            unchecked {
                _approve(owner, spender, currentAllowance - amount);
            }
        }
    }
}

abstract contract ERC20 is Context, IERC20, IERC20Metadata {
    mapping(address => uint256) private _balances;
    mapping(address => mapping(address => uint256)) private _allowances;
    uint256 private _totalSupply;
    string private _name;
    string private _symbol;
    
    constructor(string memory name_, string memory symbol_) {
        _name = name_;
        _symbol = symbol_;
    }
    
    function name() public view virtual returns (string memory) {
        return _name;
    }
    
    function symbol() public view virtual returns (string memory) {
        return _symbol;
    }
    
    function decimals() public view virtual returns (uint8) {
        return 18;
    }
    
    function totalSupply() public view virtual returns (uint256) {
        return _totalSupply;
    }
    
    function balanceOf(address account) public view virtual returns (uint256) {
        return _balances[account];
    }
    
    function transfer(address to, uint256 amount) public virtual returns (bool) {
        address owner = _msgSender();
        _transfer(owner, to, amount);
        return true;
    }
    
    function allowance(address owner, address spender) public view virtual returns (uint256) {
        return _allowances[owner][spender];
    }
    
    function approve(address spender, uint256 amount) public virtual returns (bool) {
        address owner = _msgSender();
        _approve(owner, spender, amount);
        return true;
    }
    
    function transferFrom(address from, address to, uint256 amount) public virtual returns (bool) {
        address spender = _msgSender();
        _spendAllowance(from, spender, amount);
        _transfer(from, to, amount);
        return true;
    }
    
    function _transfer(address from, address to, uint256 amount) internal virtual {
        require(from != address(0), "ERC20: transfer from the zero address");
        require(to != address(0), "ERC20: transfer to the zero address");
        
        uint256 fromBalance = _balances[from];
        require(fromBalance >= amount, "ERC20: transfer amount exceeds balance");
        unchecked {
            _balances[from] = fromBalance - amount;
            _balances[to] += amount;
        }
        emit Transfer(from, to, amount);
    }
    
    function _mint(address account, uint256 amount) internal virtual {
        require(account != address(0), "ERC20: mint to the zero address");
        _totalSupply += amount;
        unchecked {
            _balances[account] += amount;
        }
        emit Transfer(address(0), account, amount);
    }
    
    function _burn(address account, uint256 amount) internal virtual {
        require(account != address(0), "ERC20: burn from the zero address");
        uint256 accountBalance = _balances[account];
        require(accountBalance >= amount, "ERC20: burn amount exceeds balance");
        unchecked {
            _balances[account] = accountBalance - amount;
            _totalSupply -= amount;
        }
        emit Transfer(account, address(0), amount);
    }
    
    function _approve(address owner, address spender, uint256 amount) internal virtual {
        require(owner != address(0), "ERC20: approve from the zero address");
        require(spender != address(0), "ERC20: approve to the zero address");
        _allowances[owner][spender] = amount;
        emit Approval(owner, spender, amount);
    }
    
    function _spendAllowance(address owner, address spender, uint256 amount) internal virtual {
        uint256 currentAllowance = allowance(owner, spender);
        if (currentAllowance != type(uint256).max) {
            require(currentAllowance >= amount, "ERC20: insufficient allowance");
            unchecked {
                _approve(owner, spender, currentAllowance - amount);
            }
        }
    }
}

abstract contract ERC20Upgradeable is Context, IERC20, IERC20Metadata {
    mapping(address => uint256) private _balances;
    mapping(address => mapping(address => uint256)) private _allowances;
    uint256 private _totalSupply;
    string private _name;
    string private _symbol;
    
    function __ERC20_init(string memory name_, string memory symbol_) internal {
        _name = name_;
        _symbol = symbol_;
    }
    
    function name() public view virtual returns (string memory) {
        return _name;
    }
    
    function symbol() public view virtual returns (string memory) {
        return _symbol;
    }
    
    function decimals() public view virtual returns (uint8) {
        return 18;
    }
    
    function totalSupply() public view virtual returns (uint256) {
        return _totalSupply;
    }
    
    function balanceOf(address account) public view virtual returns (uint256) {
        return _balances[account];
    }
    
    function transfer(address to, uint256 amount) public virtual returns (bool) {
        address owner = _msgSender();
        _transfer(owner, to, amount);
        return true;
    }
    
    function allowance(address owner, address spender) public view virtual returns (uint256) {
        return _allowances[owner][spender];
    }
    
    function approve(address spender, uint256 amount) public virtual returns (bool) {
        address owner = _msgSender();
        _approve(owner, spender, amount);
        return true;
    }
    
    function transferFrom(address from, address to, uint256 amount) public virtual returns (bool) {
        address spender = _msgSender();
        _spendAllowance(from, spender, amount);
        _transfer(from, to, amount);
        return true;
    }
    
    function _transfer(address from, address to, uint256 amount) internal virtual {
        require(from != address(0), "ERC20: transfer from the zero address");
        require(to != address(0), "ERC20: transfer to the zero address");
        
        uint256 fromBalance = _balances[from];
        require(fromBalance >= amount, "ERC20: transfer amount exceeds balance");
        unchecked {
            _balances[from] = fromBalance - amount;
            _balances[to] += amount;
        }
        emit Transfer(from, to, amount);
    }
    
    function _mint(address account, uint256 amount) internal virtual {
        require(account != address(0), "ERC20: mint to the zero address");
        _totalSupply += amount;
        unchecked {
            _balances[account] += amount;
        }
        emit Transfer(address(0), account, amount);
    }
    
    function _burn(address account, uint256 amount) internal virtual {
        require(account != address(0), "ERC20: burn from the zero address");
        uint256 accountBalance = _balances[account];
        require(accountBalance >= amount, "ERC20: burn amount exceeds balance");
        unchecked {
            _balances[account] = accountBalance - amount;
            _totalSupply -= amount;
        }
        emit Transfer(account, address(0), amount);
    }
    
    function _approve(address owner, address spender, uint256 amount) internal virtual {
        require(owner != address(0), "ERC20: approve from the zero address");
        require(spender != address(0), "ERC20: approve to the zero address");
        _allowances[owner][spender] = amount;
        emit Approval(owner, spender, amount);
    }
    
    function _spendAllowance(address owner, address spender, uint256 amount) internal virtual {
        uint256 currentAllowance = allowance(owner, spender);
        if (currentAllowance != type(uint256).max) {
            require(currentAllowance >= amount, "ERC20: insufficient allowance");
            unchecked {
                _approve(owner, spender, currentAllowance - amount);
            }
        }
    }
}

abstract contract ERC4626Upgradeable is ERC20Upgradeable, IERC4626 {
    using Math for uint256;
    
    address private _asset;
    uint8 private _decimals;
    
    function __ERC4626_init(address asset_) internal {
        _asset = asset_;
        _decimals = IERC20Metadata(asset_).decimals();
    }
    
    function asset() public view virtual returns (address) {
        return _asset;
    }
    
    function decimals() public view virtual override(IERC20Metadata) returns (uint8) {
        return _decimals;
    }
    
    function totalAssets() public view virtual override returns (uint256) {
        return IERC20(_asset).balanceOf(address(this));
    }
    
    function convertToShares(uint256 assets) public view virtual returns (uint256) {
        uint256 supply = totalSupply();
        return supply == 0 ? assets : assets.mulDiv(supply, totalAssets());
    }
    
    function convertToAssets(uint256 shares) public view virtual returns (uint256) {
        uint256 supply = totalSupply();
        return supply == 0 ? shares : shares.mulDiv(totalAssets(), supply);
    }
    
    function previewDeposit(uint256 assets) public view virtual returns (uint256) {
        return convertToShares(assets);
    }
    
    function previewMint(uint256 shares) public view virtual returns (uint256) {
        uint256 supply = totalSupply();
        return supply == 0 ? shares : shares.mulDiv(totalAssets(), supply);
    }
    
    function previewWithdraw(uint256 assets) public view virtual returns (uint256) {
        uint256 supply = totalSupply();
        return supply == 0 ? assets : assets.mulDiv(supply, totalAssets());
    }
    
    function previewRedeem(uint256 shares) public view virtual returns (uint256) {
        return convertToAssets(shares);
    }
    
    function maxDeposit(address) public view virtual returns (uint256) {
        return type(uint256).max;
    }
    
    function maxMint(address) public view virtual returns (uint256) {
        return type(uint256).max;
    }
    
    function maxWithdraw(address owner) public view virtual returns (uint256) {
        return convertToAssets(balanceOf(owner));
    }
    
    function maxRedeem(address owner) public view virtual returns (uint256) {
        return balanceOf(owner);
    }
    
    function deposit(uint256 assets, address receiver) public virtual returns (uint256) {
        uint256 shares = previewDeposit(assets);
        _deposit(_msgSender(), receiver, assets, shares);
        return shares;
    }
    
    function mint(uint256 shares, address receiver) public virtual returns (uint256) {
        uint256 assets = previewMint(shares);
        _deposit(_msgSender(), receiver, assets, shares);
        return assets;
    }
    
    function withdraw(uint256 assets, address receiver, address owner) public virtual returns (uint256) {
        uint256 shares = previewWithdraw(assets);
        if (_msgSender() != owner) {
            _spendAllowance(owner, _msgSender(), shares);
        }
        _withdraw(owner, receiver, owner, assets, shares);
        return shares;
    }
    
    function redeem(uint256 shares, address receiver, address owner) public virtual returns (uint256) {
        uint256 assets = previewRedeem(shares);
        if (_msgSender() != owner) {
            _spendAllowance(owner, _msgSender(), shares);
        }
        _withdraw(owner, receiver, owner, assets, shares);
        return assets;
    }
    
    function _deposit(address caller, address receiver, uint256 assets, uint256 shares) internal virtual {
        SafeERC20.safeTransferFrom(IERC20(_asset), caller, address(this), assets);
        _mint(receiver, shares);
        emit Deposit(caller, receiver, assets, shares);
    }
    
    function _withdraw(address caller, address receiver, address owner, uint256 assets, uint256 shares) internal virtual {
        _burn(owner, shares);
        SafeERC20.safeTransfer(IERC20(_asset), receiver, assets);
        emit Withdraw(caller, receiver, owner, assets, shares);
    }
    
    function _spendAllowance(address owner, address spender, uint256 amount) internal virtual {
        uint256 currentAllowance = allowance(owner, spender);
        if (currentAllowance != type(uint256).max) {
            if (currentAllowance < amount) {
                revert("ERC20: insufficient allowance");
            }
            unchecked {
                _approve(owner, spender, currentAllowance - amount);
            }
        }
    }
}

abstract contract AccessControlUpgradeable is Context {
    struct RoleData {
        mapping(address => bool) members;
        bytes32 adminRole;
    }
    
    mapping(bytes32 => RoleData) private _roles;
    bytes32 public constant DEFAULT_ADMIN_ROLE = 0x00;
    
    event RoleGranted(bytes32 indexed role, address indexed account, address indexed sender);
    event RoleRevoked(bytes32 indexed role, address indexed account, address indexed sender);
    event RoleAdminChanged(bytes32 indexed role, bytes32 indexed previousAdminRole, bytes32 indexed newAdminRole);
    
    function __AccessControl_init() internal {}
    
    modifier onlyRole(bytes32 role) {
        _checkRole(role, _msgSender());
        _;
    }
    
    function hasRole(bytes32 role, address account) public view virtual returns (bool) {
        return _roles[role].members[account];
    }
    
    function getRoleAdmin(bytes32 role) public view virtual returns (bytes32) {
        return _roles[role].adminRole;
    }
    
    function grantRole(bytes32 role, address account) public virtual onlyRole(getRoleAdmin(role)) {
        _grantRole(role, account);
    }
    
    function revokeRole(bytes32 role, address account) public virtual onlyRole(getRoleAdmin(role)) {
        _revokeRole(role, account);
    }
    
    function renounceRole(bytes32 role, address account) public virtual {
        require(account == _msgSender(), "AccessControl: can only renounce roles for self");
        _revokeRole(role, account);
    }
    
    function _checkRole(bytes32 role, address account) internal view virtual {
        if (!hasRole(role, account)) {
            revert("AccessControl: account is missing role");
        }
    }
    
    function _grantRole(bytes32 role, address account) internal virtual {
        if (!hasRole(role, account)) {
            _roles[role].members[account] = true;
            emit RoleGranted(role, account, _msgSender());
        }
    }
    
    function _revokeRole(bytes32 role, address account) internal virtual {
        if (hasRole(role, account)) {
            _roles[role].members[account] = false;
            emit RoleRevoked(role, account, _msgSender());
        }
    }
    
    function _setRoleAdmin(bytes32 role, bytes32 adminRole) internal virtual {
        emit RoleAdminChanged(role, getRoleAdmin(role), adminRole);
        _roles[role].adminRole = adminRole;
    }
}

abstract contract Initializable {
    bool private _initialized;
    
    modifier initializer() {
        require(!_initialized, "Initializable: contract is already initialized");
        _initialized = true;
        _;
    }
    
    function _disableInitializers() internal {
        _initialized = true;
    }
}

abstract contract Context {
    function _msgSender() internal view virtual returns (address) {
        return tx.accounts.signer.key;
    }
    
    function _msgData() internal view virtual returns (bytes calldata) {
        return msg.data;
    }
}

interface IERC20 {
    event Transfer(address indexed from, address indexed to, uint256 value);
    event Approval(address indexed owner, address indexed spender, uint256 value);
    
    function totalSupply() external view returns (uint256);
    function balanceOf(address account) external view returns (uint256);
    function transfer(address to, uint256 amount) external returns (bool);
    function allowance(address owner, address spender) external view returns (uint256);
    function approve(address spender, uint256 amount) external returns (bool);
    function transferFrom(address from, address to, uint256 amount) external returns (bool);
}

interface IERC20Metadata is IERC20 {
    function name() external view returns (string memory);
    function symbol() external view returns (string memory);
    function decimals() external view returns (uint8);
}

library Math {
    function mulDiv(uint256 x, uint256 y, uint256 denominator) internal pure returns (uint256 result) {
        unchecked {
            uint256 prod0;
            uint256 prod1;
            
            uint256 mm = mulmod(x, y, type(uint256).max);
            prod0 = x * y;
            prod1 = mm - prod0 - (mm < prod0 ? 1 : 0);
            
            if (prod1 == 0) {
                return prod0 / denominator;
            }
            
            require(denominator > prod1, "Math: mulDiv overflow");
            
            uint256 remainder;
            remainder = mulmod(x, y, denominator);
            prod1 = prod1 - (remainder > prod0 ? 1 : 0);
            prod0 = prod0 - remainder;
            
            uint256 twos = denominator & (~denominator + 1);
            denominator = denominator / twos;
            prod0 = prod0 / twos;
            twos = (0 - twos) / twos + 1;
            
            prod0 = prod0 | (prod1 * twos);
            
            uint256 inverse = (3 * denominator) ^ 2;
            inverse = inverse * (2 - denominator * inverse);
            inverse = inverse * (2 - denominator * inverse);
            inverse = inverse * (2 - denominator * inverse);
            inverse = inverse * (2 - denominator * inverse);
            inverse = inverse * (2 - denominator * inverse);
            inverse = inverse * (2 - denominator * inverse);
            
            result = prod0 * inverse;
            return result;
        }
    }
}

library SafeERC20 {
    function safeTransfer(IERC20 token, address to, uint256 value) internal {
        require(token.transfer(to, value), "SafeERC20: transfer failed");
    }
    
    function safeTransferFrom(IERC20 token, address from, address to, uint256 value) internal {
        require(token.transferFrom(from, to, value), "SafeERC20: transferFrom failed");
    }
    
    function forceApprove(IERC20 token, address spender, uint256 value) internal {
        require(token.approve(spender, value), "SafeERC20: approve failed");
    }
}

abstract contract ReentrancyGuard {
    uint256 private constant _NOT_ENTERED = 1;
    uint256 private constant _ENTERED = 2;
    uint256 private _status;
    
    constructor() {
        _status = _NOT_ENTERED;
    }
    
    modifier nonReentrant() {
        require(_status != _ENTERED, "ReentrancyGuard: reentrant call");
        _status = _ENTERED;
        _;
        _status = _NOT_ENTERED;
    }
}

contract AaveV3Gateway is ReentrancyGuard, ERC4626Upgradeable, AccessControlUpgradeable, Initializable {
    using SafeERC20 for IERC20;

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

    event ReferralCodeUpdated(uint16 newReferralCode);

    constructor() {
        _disableInitializers();
    }

    function initialize(
        address _asset,
        string memory _name,
        string memory _symbol,
        address _pool,
        address _aToken,
        address _admin,
        uint16 _referralCode
    )
        external
        initializer
    {
        __ERC20_init(_name, _symbol);
        __ERC4626_init(_asset);
        __AccessControl_init();
        if (_admin == address(0)) revert("ZeroAddress");
        _grantRole(DEFAULT_ADMIN_ROLE, _admin);

        if (_pool == address(0)) revert("ZeroAddress");
        pool = _pool;

        if (_aToken == address(0)) revert("ZeroAddress");
        IPool.ReserveDataLegacy memory rd = IPool(_pool).getReserveData(_asset);
        if (rd.aTokenAddress != _aToken) revert("AddressMismatch");
        aToken = _aToken;
        referralCode = _referralCode;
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

    function setReferralCode(uint16 _referralCode) external onlyRole(DEFAULT_ADMIN_ROLE) {
        referralCode = _referralCode;
        emit ReferralCodeUpdated(_referralCode);
    }

    function totalAssets() public view override returns (uint256) {
        return IERC20(aToken).balanceOf(address(this));
    }

    function maxDeposit(address) public view override returns (uint256) {
        IPool.ReserveDataLegacy memory rd = IPool(pool).getReserveData(asset());
        uint256 c = rd.configuration.data;
        bool isActive = _bit(c, ACTIVE_BIT);
        bool isFrozen = _bit(c, FROZEN_BIT);
        bool isPaused = _bit(c, PAUSED_BIT);
        if (!(isActive && !isFrozen && !isPaused)) return 0;
        uint256 supplyCapWhole = _supplyCapWhole(c);
        if (supplyCapWhole == 0) return type(uint256).max;
        uint8 dec = _decimals(c);
        uint256 supplyCap = supplyCapWhole * 10 ** uint256(dec);
        uint256 totalSupply = IERC20(aToken).totalSupply();
        if (totalSupply >= supplyCap) return 0;
        return supplyCap - totalSupply;
    }

    function deposit(uint256 _assets, address _receiver) public override nonReentrant returns (uint256) {
        if (_assets == 0) revert("ZeroAssets");
        uint256 shares = ERC4626Upgradeable.deposit(_assets, _receiver);
        IERC20(asset()).forceApprove(pool, _assets);
        IPool(pool).supply(asset(), _assets, address(this), referralCode);
        return shares;
    }

    function maxMint(address) public view override returns (uint256) {
        IPool.ReserveDataLegacy memory rd = IPool(pool).getReserveData(asset());
        uint256 c = rd.configuration.data;
        bool isActive = _bit(c, ACTIVE_BIT);
        bool isFrozen = _bit(c, FROZEN_BIT);
        bool isPaused = _bit(c, PAUSED_BIT);
        if (!(isActive && !isFrozen && !isPaused)) return 0;
        uint256 supplyCapWhole = _supplyCapWhole(c);
        if (supplyCapWhole == 0) return type(uint256).max;

        uint8 dec = _decimals(c);
        uint256 supplyCap = supplyCapWhole * 10 ** uint256(dec);
        uint256 totalSupply = IERC20(aToken).totalSupply();
        if (totalSupply >= supplyCap) return 0;
        return convertToShares(supplyCap - totalSupply);
    }

    function mint(uint256 _shares, address _receiver) public override nonReentrant returns (uint256) {
        if (_shares == 0) revert("ZeroShares");
        uint256 assets = ERC4626Upgradeable.mint(_shares, _receiver);
        IERC20(asset()).forceApprove(pool, assets);
        IPool(pool).supply(asset(), assets, address(this), referralCode);
        return assets;
    }

    function maxWithdraw(address _owner) public view override returns (uint256) {
        IPool.ReserveDataLegacy memory rd = IPool(pool).getReserveData(asset());
        uint256 c = rd.configuration.data;
        bool isActive = _bit(c, ACTIVE_BIT);
        bool isPaused = _bit(c, PAUSED_BIT);
        if (!(isActive && !isPaused)) return 0;
        uint256 availableLiquidity = IERC20(asset()).balanceOf(aToken);
        uint256 ownerAssets = previewRedeem(balanceOf(_owner));
        return availableLiquidity < ownerAssets ? availableLiquidity : ownerAssets;
    }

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
        if (_assets == 0) revert("ZeroAssets");
        uint256 maxAssets = maxWithdraw(_owner);
        if (_assets > maxAssets) revert("ERC4626ExceededMaxWithdraw");
        uint256 shares = previewWithdraw(_assets);
        if (_msgSender() != _owner) _spendAllowance(_owner, _msgSender(), shares);
        _burn(_owner, shares);
        IPool(pool).withdraw(asset(), _assets, _receiver);
        emit Withdraw(_msgSender(), _receiver, _owner, _assets, shares);
        return shares;
    }

    function maxRedeem(address _owner) public view override returns (uint256) {
        IPool.ReserveDataLegacy memory rd = IPool(pool).getReserveData(asset());
        uint256 c = rd.configuration.data;
        bool isActive = _bit(c, ACTIVE_BIT);
        bool isPaused = _bit(c, PAUSED_BIT);
        if (!(isActive && !isPaused)) return 0;
        uint256 ownerShares = balanceOf(_owner);
        uint256 availableLiquidity = IERC20(asset()).balanceOf(aToken);
        uint256 availableShares = convertToShares(availableLiquidity);
        return availableShares < ownerShares ? availableShares : ownerShares;
    }

    function redeem(uint256 _shares, address _receiver, address _owner) public override nonReentrant returns (uint256) {
        if (_shares == 0) revert("ZeroShares");
        uint256 maxShares_ = maxRedeem(_owner);
        if (_shares > maxShares_) revert("ERC4626ExceededMaxRedeem");
        if (_msgSender() != _owner) _spendAllowance(_owner, _msgSender(), _shares);
        uint256 assets = previewRedeem(_shares);
        if (assets == 0) revert("ZeroAssets");
        _burn(_owner, _shares);
        IPool(pool).withdraw(asset(), assets, _receiver);
        emit Withdraw(_msgSender(), _receiver, _owner, assets, _shares);
        return assets;
    }
}