// SPDX-License-Identifier: Unlicense
// All Rights Reserved © Yield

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

contract AaveV3Gateway {
    uint256 private constant ACTIVE_BIT = 56;
    uint256 private constant FROZEN_BIT = 57;
    uint256 private constant PAUSED_BIT = 60;
    uint256 private constant DECIMALS_SHIFT = 48;
    uint256 private constant DECIMALS_MASK = 0xFF;
    uint256 private constant SUPPLY_CAP_SHIFT = 116;
    uint256 private constant CAP_BITS = 36;
    uint256 private constant CAP_MASK = (uint256(1) << CAP_BITS) - 1;

    bytes32 public constant DEFAULT_ADMIN_ROLE = 0x00;

    address public pool;
    address public aToken;
    uint16 public referralCode;

    string private _name;
    string private _symbol;
    address private _asset;
    uint8 private _decimals;

    mapping(address => uint256) private _balances;
    mapping(address => mapping(address => uint256)) private _allowances;
    uint256 private _totalSupply;

    event ReferralCodeUpdated(uint16 newReferralCode);
    event Deposit(address indexed sender, address indexed owner, uint256 assets, uint256 shares);
    event Withdraw(address indexed sender, address indexed receiver, address indexed owner, uint256 assets, uint256 shares);
    event Transfer(address indexed from, address indexed to, uint256 value);
    event Approval(address indexed owner, address indexed spender, uint256 value);

    bool private _initialized;
    bool private _locked;

    mapping(bytes32 => mapping(address => bool)) private _roles;

    constructor() {
        _initialized = true;
    }

    function initialize(
        address _assetAddr,
        string memory _nameStr,
        string memory _symbolStr,
        address _pool,
        address _aToken,
        address _admin,
        uint16 _referralCode
    ) external {
        require(!_initialized, "Already initialized");
        _initialized = true;

        _name = _nameStr;
        _symbol = _symbolStr;
        _asset = _assetAddr;
        _decimals = 18;

        require(_admin != address(0), "Zero address");
        _grantRole(DEFAULT_ADMIN_ROLE, _admin);

        require(_pool != address(0), "Zero address");
        pool = _pool;

        require(_aToken != address(0), "Zero address");
        IPool.ReserveDataLegacy memory rd = IPool(_pool).getReserveData(_assetAddr);
        require(rd.aTokenAddress == _aToken, "Address mismatch");
        aToken = _aToken;
        referralCode = _referralCode;
    }

    modifier nonReentrant() {
        require(!_locked, "ReentrancyGuard: reentrant call");
        _locked = true;
        _;
        _locked = false;
    }

    modifier onlyRole(bytes32 role) {
        require(hasRole(role, msg.sender), "AccessControl: sender missing role");
        _;
    }

    function _bit(uint256 data, uint256 bit) internal pure returns (bool) {
        return ((data >> bit) & 1) == 1;
    }

    function _decimalsOf(uint256 data) internal pure returns (uint8) {
        return uint8((data >> DECIMALS_SHIFT) & DECIMALS_MASK);
    }

    function _supplyCapWhole(uint256 data) internal pure returns (uint256) {
        return (data >> SUPPLY_CAP_SHIFT) & CAP_MASK;
    }

    function setReferralCode(uint16 _referralCode) external onlyRole(DEFAULT_ADMIN_ROLE) {
        referralCode = _referralCode;
        emit ReferralCodeUpdated(_referralCode);
    }

    function totalAssets() public view returns (uint256) {
        return IERC20(aToken).balanceOf(address(this));
    }

    function maxDeposit(address) public view returns (uint256) {
        IPool.ReserveDataLegacy memory rd = IPool(pool).getReserveData(asset());
        uint256 c = rd.configuration.data;
        bool isActive = _bit(c, ACTIVE_BIT);
        bool isFrozen = _bit(c, FROZEN_BIT);
        bool isPaused = _bit(c, PAUSED_BIT);
        if (!(isActive && !isFrozen && !isPaused)) return 0;
        uint256 supplyCapWhole = _supplyCapWhole(c);
        if (supplyCapWhole == 0) return type(uint256).max;
        uint8 dec = _decimalsOf(c);
        uint256 supplyCap = supplyCapWhole * 10 ** uint256(dec);
        uint256 totalSupply = IERC20(aToken).totalSupply();
        if (totalSupply >= supplyCap) return 0;
        return supplyCap - totalSupply;
    }

    function deposit(uint256 _assets, address _receiver) public nonReentrant returns (uint256) {
        require(_assets > 0, "Zero assets");
        uint256 shares = _deposit(_assets, _receiver);
        IERC20(asset()).forceApprove(pool, _assets);
        IPool(pool).supply(asset(), _assets, address(this), referralCode);
        return shares;
    }

    function maxMint(address) public view returns (uint256) {
        IPool.ReserveDataLegacy memory rd = IPool(pool).getReserveData(asset());
        uint256 c = rd.configuration.data;
        bool isActive = _bit(c, ACTIVE_BIT);
        bool isFrozen = _bit(c, FROZEN_BIT);
        bool isPaused = _bit(c, PAUSED_BIT);
        if (!(isActive && !isFrozen && !isPaused)) return 0;
        uint256 supplyCapWhole = _supplyCapWhole(c);
        if (supplyCapWhole == 0) return type(uint256).max;

        uint8 dec = _decimalsOf(c);
        uint256 supplyCap = supplyCapWhole * 10 ** uint256(dec);
        uint256 totalSupply = IERC20(aToken).totalSupply();
        if (totalSupply >= supplyCap) return 0;
        return convertToShares(supplyCap - totalSupply);
    }

    function mint(uint256 _shares, address _receiver) public nonReentrant returns (uint256) {
        require(_shares > 0, "Zero shares");
        uint256 assets = _mint(_shares, _receiver);
        IERC20(asset()).forceApprove(pool, assets);
        IPool(pool).supply(asset(), assets, address(this), referralCode);
        return assets;
    }

    function maxWithdraw(address _owner) public view returns (uint256) {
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
    ) public nonReentrant returns (uint256) {
        require(_assets > 0, "Zero assets");
        uint256 maxAssets = maxWithdraw(_owner);
        require(_assets <= maxAssets, "ERC4626: withdraw more than max");
        uint256 shares = previewWithdraw(_assets);
        if (msg.sender != _owner) _spendAllowance(_owner, msg.sender, shares);
        _burn(_owner, shares);
        IPool(pool).withdraw(asset(), _assets, _receiver);
        emit Withdraw(msg.sender, _receiver, _owner, _assets, shares);
        return shares;
    }

    function maxRedeem(address _owner) public view returns (uint256) {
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

    function redeem(uint256 _shares, address _receiver, address _owner) public nonReentrant returns (uint256) {
        require(_shares > 0, "Zero shares");
        uint256 maxShares_ = maxRedeem(_owner);
        require(_shares <= maxShares_, "ERC4626: redeem more than max");
        if (msg.sender != _owner) _spendAllowance(_owner, msg.sender, _shares);
        uint256 assets = previewRedeem(_shares);
        require(assets > 0, "Zero assets");
        _burn(_owner, _shares);
        IPool(pool).withdraw(asset(), assets, _receiver);
        emit Withdraw(msg.sender, _receiver, _owner, assets, _shares);
        return assets;
    }

    // ERC20 functions
    function name() public view returns (string memory) {
        return _name;
    }

    function symbol() public view returns (string memory) {
        return _symbol;
    }

    function decimals() public view returns (uint8) {
        return _decimals;
    }

    function totalSupply() public view returns (uint256) {
        return _totalSupply;
    }

    function balanceOf(address account) public view returns (uint256) {
        return _balances[account];
    }

    function transfer(address to, uint256 amount) public returns (bool) {
        _transfer(msg.sender, to, amount);
        return true;
    }

    function allowance(address owner, address spender) public view returns (uint256) {
        return _allowances[owner][spender];
    }

    function approve(address spender, uint256 amount) public returns (bool) {
        _approve(msg.sender, spender, amount);
        return true;
    }

    function transferFrom(address from, address to, uint256 amount) public returns (bool) {
        _spendAllowance(from, msg.sender, amount);
        _transfer(from, to, amount);
        return true;
    }

    function _transfer(address from, address to, uint256 amount) internal {
        require(from != address(0), "ERC20: transfer from zero");
        require(to != address(0), "ERC20: transfer to zero");
        require(_balances[from] >= amount, "ERC20: transfer amount exceeds balance");
        _balances[from] -= amount;
        _balances[to] += amount;
        emit Transfer(from, to, amount);
    }

    function _approve(address owner, address spender, uint256 amount) internal {
        require(owner != address(0), "ERC20: approve from zero");
        require(spender != address(0), "ERC20: approve to zero");
        _allowances[owner][spender] = amount;
        emit Approval(owner, spender, amount);
    }

    function _spendAllowance(address owner, address spender, uint256 amount) internal {
        uint256 currentAllowance = _allowances[owner][spender];
        if (currentAllowance != type(uint256).max) {
            require(currentAllowance >= amount, "ERC20: insufficient allowance");
            _approve(owner, spender, currentAllowance - amount);
        }
    }

    function _mint(address account, uint256 amount) internal {
        require(account != address(0), "ERC20: mint to zero");
        _totalSupply += amount;
        _balances[account] += amount;
        emit Transfer(address(0), account, amount);
    }

    function _burn(address account, uint256 amount) internal {
        require(account != address(0), "ERC20: burn from zero");
        require(_balances[account] >= amount, "ERC20: burn amount exceeds balance");
        _balances[account] -= amount;
        _totalSupply -= amount;
        emit Transfer(account, address(0), amount);
    }

    // ERC4626 functions
    function asset() public view returns (address) {
        return _asset;
    }

    function convertToShares(uint256 assets) public view returns (uint256) {
        uint256 supply = totalSupply();
        return supply == 0 ? assets : mulDiv(assets, supply, totalAssets());
    }

    function convertToAssets(uint256 shares) public view returns (uint256) {
        uint256 supply = totalSupply();
        return supply == 0 ? shares : mulDiv(shares, totalAssets(), supply);
    }

    function previewDeposit(uint256 assets) public view returns (uint256) {
        return convertToShares(assets);
    }

    function previewMint(uint256 shares) public view returns (uint256) {
        uint256 supply = totalSupply();
        return supply == 0 ? shares : mulDiv(shares, totalAssets(), supply);
    }

    function previewWithdraw(uint256 assets) public view returns (uint256) {
        uint256 supply = totalSupply();
        return supply == 0 ? assets : mulDiv(assets, supply, totalAssets());
    }

    function previewRedeem(uint256 shares) public view returns (uint256) {
        return convertToAssets(shares);
    }

    function _deposit(uint256 assets, address receiver) internal returns (uint256) {
        require(assets <= maxDeposit(receiver), "ERC4626: deposit more than max");
        uint256 shares = previewDeposit(assets);
        _transferFrom(msg.sender, address(this), assets);
        _mint(receiver, shares);
        emit Deposit(msg.sender, receiver, assets, shares);
        return shares;
    }

    function _mint(uint256 shares, address receiver) internal returns (uint256) {
        require(shares <= maxMint(receiver), "ERC4626: mint more than max");
        uint256 assets = previewMint(shares);
        _transferFrom(msg.sender, address(this), assets);
        _mint(receiver, shares);
        emit Deposit(msg.sender, receiver, assets, shares);
        return assets;
    }

    function _transferFrom(address from, address to, uint256 amount) internal {
        if (from == address(this)) {
            _transfer(from, to, amount);
        } else {
            _spendAllowance(from, msg.sender, amount);
            _transfer(from, to, amount);
        }
    }

    // AccessControl functions
    function _grantRole(bytes32 role, address account) internal {
        _roles[role][account] = true;
    }

    function hasRole(bytes32 role, address account) public view returns (bool) {
        return _roles[role][account];
    }

    // Math helper
    function mulDiv(uint256 x, uint256 y, uint256 denominator) internal pure returns (uint256 result) {
        unchecked {
            uint256 prod0;
            uint256 prod1;
            assembly {
                let mm := mulmod(x, y, not(0))
                prod0 := mul(x, y)
                prod1 := sub(sub(mm, prod0), lt(mm, prod0))
            }

            if (prod1 == 0) {
                require(denominator > 0, "Division by zero");
                assembly {
                    result := div(prod0, denominator)
                }
                return result;
            }

            require(denominator > prod1, "Math: mulDiv overflow");

            uint256 remainder;
            assembly {
                remainder := mulmod(x, y, denominator)
                prod1 := sub(prod1, gt(remainder, prod0))
                prod0 := sub(prod0, remainder)
            }

            uint256 twos = denominator & (~denominator + 1);
            assembly {
                denominator := div(denominator, twos)
                prod0 := div(prod0, twos)
                twos := add(div(sub(0, twos), twos), 1)
            }

            prod0 |= prod1 * twos;

            uint256 inverse = (3 * denominator) ^ 2;
            inverse *= 2 - denominator * inverse;
            inverse *= 2 - denominator * inverse;
            inverse *= 2 - denominator * inverse;
            inverse *= 2 - denominator * inverse;
            inverse *= 2 - denominator * inverse;
            inverse *= 2 - denominator * inverse;

            result = prod0 * inverse;
            return result;
        }
    }
}

// Minimal IERC20 interface
interface IERC20 {
    function totalSupply() external view returns (uint256);
    function balanceOf(address account) external view returns (uint256);
    function transfer(address to, uint256 amount) external returns (bool);
    function allowance(address owner, address spender) external view returns (uint256);
    function approve(address spender, uint256 amount) external returns (bool);
    function transferFrom(address from, address to, uint256 amount) external returns (bool);
    function forceApprove(address spender, uint256 amount) external;
}