// SPDX-License-Identifier: Unlicense
// All Rights Reserved © Yield
pragma solidity ^0.8.30;

/// @title AaveV3Gateway
/// @notice ERC-4626 wrapper that routes deposits into Aave V3 and sources withdrawals from Aave V3 liquidity.
/// @dev
/// - Shares represent a pro-rata claim on this contract's aToken balance (see {totalAssets}).
/// - On deposit/mint, assets are first deposited into the ERC-4626 vault, then supplied to Aave via {IPool.supply}.
/// - On withdraw/redeem, shares are burned in the ERC-4626 vault, then assets are pulled from Aave via {IPool.withdraw}
///   and transferred to the receiver.
/// - maxDeposit/maxMint enforce Aave reserve status (active, not frozen, not paused) and the supply cap when set.
/// - maxWithdraw/maxRedeem additionally account for currently available underlying liquidity in the aToken contract.
/// - Uses {ReentrancyGuard} for reentrancy protection.
/// - Upgradeable and intended for proxy use; constructor disables initializers and {initialize} must be called exactly
/// once.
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

    /// @notice Aave V3 Pool used for supplying and withdrawing the underlying asset.
    address public pool;

    /// @notice The Aave aToken corresponding to {asset} held by this vault.
    /// @dev {totalAssets} is defined as this contract's aToken balance.
    address public aToken;

    /// @notice Aave referral code forwarded to {IPool.supply}.
    uint16 public referralCode;

    /// @notice The underlying asset address.
    address private _asset;

    /// @notice The number of decimals of the underlying asset.
    uint8 private _assetDecimals;

    /// @notice Event emitted when refferral code is updated.
    /// @param newReferralCode The new referral code.
    event ReferralCodeUpdated(uint16 newReferralCode);

    /// @notice Event emitted when tokens are transferred.
    event Transfer(address indexed from, address indexed to, uint256 value);

    /// @notice Event emitted when an approval is made.
    event Approval(address indexed owner, address indexed spender, uint256 value);

    /// @notice Event emitted when a deposit is made.
    event Deposit(address indexed caller, address indexed receiver, uint256 assets, uint256 shares);

    /// @notice Event emitted when a withdrawal is made.
    event Withdraw(address indexed caller, address indexed receiver, address indexed owner, uint256 assets, uint256 shares);

    /// @notice Event emitted when a role is granted.
    event RoleGranted(bytes32 indexed role, address indexed account, address indexed sender);

    /// @notice Storage for balances.
    mapping(address => uint256) private _balances;

    /// @notice Storage for allowances.
    mapping(address => mapping(address => uint256)) private _allowances;

    /// @notice Storage for total supply.
    uint256 private _totalSupply;

    /// @notice Storage for name.
    string private _name_;

    /// @notice Storage for symbol.
    string private _symbol_;

    /// @notice Storage for decimals.
    uint8 private _decimals_;

    /// @notice Storage for initialization flag.
    bool private _initialized;

    /// @notice Storage for roles.
    struct RoleData {
        mapping(address => bool) members;
    }

    /// @notice Storage for roles.
    mapping(bytes32 => RoleData) private _roles;

    /// @dev Disables initializer on the implementation contract.
    constructor() {
        _initialized = true;
    }

    /// @notice Initializes the upgradeable ERC-4626 vault wrapper.
    /// @dev
    /// - MUST be called exactly once (initializer).
    /// - Initializes ERC20 name/symbol, ERC4626 underlying asset, and AccessControl.
    /// - Grants {DEFAULT_ADMIN_ROLE} to specified initial admin
    /// - Stores the Aave `referralCode` used on supply operations.
    /// @param _asset The underlying ERC20 asset deposited into Aave.
    /// @param _name ERC20 share token name.
    /// @param _symbol ERC20 share token symbol.
    /// @param _admin Address to be granted {DEFAULT_ADMIN_ROLE}.
    /// @param _referralCode Aave referral code forwarded to {IPool.supply}.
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
    {
        require(!_initialized, "Already initialized");
        _initialized = true;
        _name_ = _name;
        _symbol_ = _symbol;
        _decimals_ = 18;
        _asset = _asset;
        _assetDecimals = IERC20(_asset).decimals();
        if (_admin == address(0)) revert ZeroAddress();
        _grantRole(DEFAULT_ADMIN_ROLE, _admin);

        // setup pool
        if (_pool == address(0)) revert ZeroAddress();
        pool = _pool;

        // setup aToken
        if (_aToken == address(0)) revert ZeroAddress();
        DataTypes.ReserveDataLegacy memory rd = IPool(_pool).getReserveData(_asset);
        if (rd.aTokenAddress != _aToken) revert AddressMismatch();
        aToken = _aToken;
        referralCode = _referralCode;
    }

    /// @notice Reads a single bit from a packed Aave configuration word.
    /// @param data Packed configuration data.
    /// @param bit Bit index to read.
    /// @return True if the bit is set.
    function _bit(uint256 data, uint256 bit) internal pure returns (bool) {
        return ((data >> bit) & 1) == 1;
    }

    /// @notice Extracts the underlying asset decimals encoded in Aave configuration.
    /// @param data Packed configuration data.
    /// @return The decimals value.
    function _decimals(uint256 data) internal pure returns (uint8) {
        // forge-lint: disable-next-line(unsafe-typecast)
        return uint8((data >> DECIMALS_SHIFT) & DECIMALS_MASK);
    }

    /// @notice Extracts the supply cap (whole units) encoded in Aave configuration.
    /// @dev The returned value must be scaled by `10 ** decimals` to obtain the cap in underlying units.
    /// @param data Packed configuration data.
    /// @return Supply cap expressed in whole tokens (pre-decimal scaling).
    function _supplyCapWhole(uint256 data) internal pure returns (uint256) {
        return (data >> SUPPLY_CAP_SHIFT) & CAP_MASK;
    }

    /// @notice Updates the Aave referral code used for subsequent supplies.
    /// @param _referralCode The new referral code.
    /// @dev Only callable by {DEFAULT_ADMIN_ROLE}.
    function setReferralCode(uint16 _referralCode) external onlyRole(DEFAULT_ADMIN_ROLE) {
        referralCode = _referralCode;
        emit ReferralCodeUpdated(_referralCode);
    }

    /// @notice Returns the total amount of underlying assets managed by the vault.
    /// @dev Defined as this contract's aToken balance (not the underlying balance).
    /// @return Total assets in underlying units.
    function totalAssets() public view returns (uint256) {
        return IERC20(aToken).balanceOf(address(this));
    }

    /// @notice Returns the underlying asset address.
    /// @return The underlying asset address.
    function asset() public view returns (address) {
        return _asset;
    }

    /// @notice Returns the number of decimals of the underlying asset.
    /// @return The number of decimals.
    function decimals() public view returns (uint8) {
        return _assetDecimals;
    }

    /// @notice Converts assets to shares.
    /// @param assets The amount of assets.
    /// @return The amount of shares.
    function convertToShares(uint256 assets) public view returns (uint256) {
        uint256 supply = totalSupply();
        return supply == 0 ? assets : assets * supply / totalAssets();
    }

    /// @notice Converts shares to assets.
    /// @param shares The amount of shares.
    /// @return The amount of assets.
    function convertToAssets(uint256 shares) public view returns (uint256) {
        uint256 supply = totalSupply();
        return supply == 0 ? shares : shares * totalAssets() / supply;
    }

    /// @notice Preview deposit.
    /// @param assets The amount of assets.
    /// @return The amount of shares.
    function previewDeposit(uint256 assets) public view returns (uint256) {
        return convertToShares(assets);
    }

    /// @notice Preview mint.
    /// @param shares The amount of shares.
    /// @return The amount of assets.
    function previewMint(uint256 shares) public view returns (uint256) {
        uint256 supply = totalSupply();
        return supply == 0 ? shares : shares * totalAssets() / supply;
    }

    /// @notice Preview withdraw.
    /// @param assets The amount of assets.
    /// @return The amount of shares.
    function previewWithdraw(uint256 assets) public view returns (uint256) {
        uint256 supply = totalSupply();
        return supply == 0 ? assets : assets * supply / totalAssets();
    }

    /// @notice Preview redeem.
    /// @param shares The amount of shares.
    /// @return The amount of assets.
    function previewRedeem(uint256 shares) public view returns (uint256) {
        return convertToAssets(shares);
    }

    /// @notice Maximum amount of assets that may be deposited for a receiver.
    /// @dev
    /// Returns 0 if the Aave reserve is inactive, frozen, or paused.
    /// If the reserve supply cap is 0 (interpreted by Aave as "no cap"), returns max uint256.
    /// Otherwise returns remaining cap headroom in underlying units.
    /// @return Maximum deposit amount in underlying units.
    function maxDeposit(address) public view returns (uint256) {
        DataTypes.ReserveDataLegacy memory rd = IPool(pool).getReserveData(address(asset()));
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

    /// @notice Deposits `assets` and mints shares to `receiver`, then supplies assets into Aave.
    /// @dev
    /// - Uses reentrancy guard.
    /// - After ERC-4626 accounting, approves the Aave pool for `assets` and calls {IPool.supply}.
    /// @param _assets Amount of underlying assets to deposit.
    /// @param _receiver Address receiving minted shares.
    /// @return shares Amount of shares minted.
    function deposit(uint256 _assets, address _receiver) public nonReentrant returns (uint256) {
        if (_assets == 0) revert ZeroAssets();
        uint256 maxAssets = maxDeposit(_receiver);
        if (_assets > maxAssets) revert ERC4626ExceededMaxDeposit(_receiver, _assets, maxAssets);
        uint256 shares = previewDeposit(_assets);
        _deposit(msg.sender, _receiver, _assets, shares);
        IERC20(asset()).forceApprove(pool, _assets);
        IPool(pool).supply(address(asset()), _assets, address(this), referralCode);
        return shares;
    }

    /// @notice Maximum amount of shares that may be minted for a receiver.
    /// @dev
    /// Returns 0 if the Aave reserve is inactive, frozen, or paused.
    /// If the reserve supply cap is 0, returns max uint256.
    /// Otherwise returns share amount corresponding to remaining cap headroom.
    /// @return Maximum mint amount in shares.
    function maxMint(address) public view returns (uint256) {
        DataTypes.ReserveDataLegacy memory rd = IPool(pool).getReserveData(address(asset()));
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

    /// @notice Mints `shares` to `receiver` by depositing assets, then supplies the assets into Aave.
    /// @dev
    /// - Uses reentrancy guard.
    /// - After ERC-4626 accounting, approves the Aave pool for `assets` and calls {IPool.supply}.
    /// @param _shares Amount of shares to mint.
    /// @param _receiver Address receiving minted shares.
    /// @return assets Amount of underlying assets deposited.
    function mint(uint256 _shares, address _receiver) public nonReentrant returns (uint256) {
        if (_shares == 0) revert ZeroShares();
        uint256 maxShares = maxMint(_receiver);
        if (_shares > maxShares) revert ERC4626ExceededMaxMint(_receiver, _shares, maxShares);
        uint256 assets = previewMint(_shares);
        _deposit(msg.sender, _receiver, assets, _shares);
        IERC20(asset()).forceApprove(pool, assets);
        IPool(pool).supply(address(asset()), assets, address(this), referralCode);
        return assets;
    }

    /// @notice Maximum amount of assets that may be withdrawn by `owner`.
    /// @dev
    /// Returns 0 if the Aave reserve is inactive or paused.
    /// Limited by:
    /// - the owner's redeemable assets (based on their share balance), and
    /// - current available underlying liquidity held by the aToken contract.
    /// @param _owner Address whose shares would be burned.
    /// @return Maximum withdrawable assets in underlying units.
    function maxWithdraw(address _owner) public view returns (uint256) {
        DataTypes.ReserveDataLegacy memory rd = IPool(pool).getReserveData(address(asset()));
        uint256 c = rd.configuration.data;
        bool isActive = _bit(c, ACTIVE_BIT);
        bool isPaused = _bit(c, PAUSED_BIT);
        if (!(isActive && !isPaused)) return 0;
        uint256 availableLiquidity = IERC20(asset()).balanceOf(aToken);
        uint256 ownerAssets = previewRedeem(balanceOf(_owner));
        return availableLiquidity < ownerAssets ? availableLiquidity : ownerAssets;
    }

    /// @notice Withdraws `assets` to `receiver` by burning shares from `owner`, pulling liquidity from Aave.
    /// @dev
    /// - Uses reentrancy guard.
    /// - If `msg.sender != owner`, allowance is spent.
    /// - Calls {IPool.withdraw} specifying `receiver` as the destination
    /// @param _assets Amount of underlying assets to withdraw.
    /// @param _receiver Address receiving underlying assets.
    /// @param _owner Address whose shares are burned.
    /// @return shares Amount of shares burned.
    function withdraw(
        uint256 _assets,
        address _receiver,
        address _owner
    )
        public
        nonReentrant
        returns (uint256)
    {
        if (_assets == 0) revert ZeroAssets();
        uint256 maxAssets = maxWithdraw(_owner);
        if (_assets > maxAssets) revert ERC4626ExceededMaxWithdraw(_owner, _assets, maxAssets);
        uint256 shares = previewWithdraw(_assets);
        if (msg.sender != _owner) _spendAllowance(_owner, msg.sender, shares);
        _burn(_owner, shares);
        IPool(pool).withdraw(address(asset()), _assets, _receiver);
        emit Withdraw(msg.sender, _receiver, _owner, _assets, shares);
        return shares;
    }

    /// @notice Maximum amount of shares that may be redeemed by `owner`.
    /// @dev
    /// Returns 0 if the Aave reserve is inactive or paused.
    /// Limited by:
    /// - the owner's share balance, and
    /// - current available underlying liquidity (converted to shares).
    /// @param _owner Address whose shares would be redeemed.
    /// @return Maximum redeemable shares.
    function maxRedeem(address _owner) public view returns (uint256) {
        DataTypes.ReserveDataLegacy memory rd = IPool(pool).getReserveData(address(asset()));
        uint256 c = rd.configuration.data;
        bool isActive = _bit(c, ACTIVE_BIT);
        bool isPaused = _bit(c, PAUSED_BIT);
        if (!(isActive && !isPaused)) return 0;
        uint256 ownerShares = balanceOf(_owner);
        uint256 availableLiquidity = IERC20(asset()).balanceOf(aToken);
        uint256 availableShares = convertToShares(availableLiquidity);
        return availableShares < ownerShares ? availableShares : ownerShares;
    }

    /// @notice Redeems `shares` from `owner` to `receiver`, pulling underlying from Aave.
    /// @dev
    /// - Uses reentrancy guard.
    /// - If `msg.sender != owner`, allowance is spent before burning shares.
    /// - Calls {IPool.withdraw} specifying `receiver` as the destination
    /// @param _shares Amount of shares to redeem.
    /// @param _receiver Address receiving underlying assets.
    /// @param _owner Address whose shares are burned.
    /// @return assets Amount of underlying assets withdrawn.
    function redeem(uint256 _shares, address _receiver, address _owner) public nonReentrant returns (uint256) {
        if (_shares == 0) revert ZeroShares();
        uint256 maxShares_ = maxRedeem(_owner);
        if (_shares > maxShares_) revert ERC4626ExceededMaxRedeem(_owner, _shares, maxShares_);
        if (msg.sender != _owner) _spendAllowance(_owner, msg.sender, _shares);
        uint256 assets = previewRedeem(_shares);
        if (assets == 0) revert ZeroAssets();
        _burn(_owner, _shares);
        IPool(pool).withdraw(address(asset()), assets, _receiver);
        emit Withdraw(msg.sender, _receiver, _owner, assets, _shares);
        return assets;
    }

    /// @notice Internal deposit function.
    /// @param caller The caller of the deposit.
    /// @param receiver The receiver of the shares.
    /// @param assets The amount of assets.
    /// @param shares The amount of shares.
    function _deposit(address caller, address receiver, uint256 assets, uint256 shares) internal {
        if (assets == 0) revert ZeroAssets();
        if (shares == 0) revert ZeroShares();
        IERC20(asset()).safeTransferFrom(caller, address(this), assets);
        _mint(receiver, shares);
        emit Deposit(caller, receiver, assets, shares);
    }

    /// @notice Internal function to disable initializers.
    function _disableInitializers() internal {
        _initialized = true;
    }

    /// @notice Internal function to check if caller has role.
    /// @param role The role to check.
    function _checkRole(bytes32 role) internal view {
        if (!hasRole(role, msg.sender)) {
            revert AccessControlUnauthorizedAccount(msg.sender, role);
        }
    }

    /// @notice Modifier to check if caller has role.
    /// @param role The role to check.
    modifier onlyRole(bytes32 role) {
        _checkRole(role);
        _;
    }

    /// @notice Internal function to grant role.
    /// @param role The role to grant.
    /// @param account The account to grant the role to.
    function _grantRole(bytes32 role, address account) internal {
        if (account == address(0)) revert ZeroAddress();
        _roles[role].members[account] = true;
        emit RoleGranted(role, account, msg.sender);
    }

    /// @notice Check if account has role.
    /// @param role The role to check.
    /// @param account The account to check.
    /// @return True if account has role.
    function hasRole(bytes32 role, address account) public view returns (bool) {
        return _roles[role].members[account];
    }

    /// @notice Internal function to spend allowance.
    /// @param owner The owner of the tokens.
    /// @param spender The spender of the tokens.
    /// @param amount The amount to spend.
    function _spendAllowance(address owner, address spender, uint256 amount) internal {
        uint256 currentAllowance = allowance(owner, spender);
        if (currentAllowance != type(uint256).max) {
            if (currentAllowance < amount) revert ERC20InsufficientAllowance(spender, currentAllowance, amount);
            _approve(owner, spender, currentAllowance - amount);
        }
    }

    /// @notice Internal function to approve.
    /// @param owner The owner of the tokens.
    /// @param spender The spender of the tokens.
    /// @param amount The amount to approve.
    function _approve(address owner, address spender, uint256 amount) internal {
        if (owner == address(0)) revert ERC20InvalidApprover(address(0));
        if (spender == address(0)) revert ERC20InvalidSpender(address(0));
        _allowances[owner][spender] = amount;
        emit Approval(owner, spender, amount);
    }

    /// @notice Internal function to mint tokens.
    /// @param account The account to mint to.
    /// @param amount The amount to mint.
    function _mint(address account, uint256 amount) internal {
        if (account == address(0)) revert ERC20InvalidReceiver(address(0));
        _totalSupply += amount;
        _balances[account] += amount;
        emit Transfer(address(0), account, amount);
    }

    /// @notice Internal function to burn tokens.
    /// @param account The account to burn from.
    /// @param amount The amount to burn.
    function _burn(address account, uint256 amount) internal {
        if (account == address(0)) revert ERC20InvalidSender(address(0));
        uint256 accountBalance = _balances[account];
        if (accountBalance < amount) revert ERC20InsufficientBalance(account, accountBalance, amount);
        _balances[account] = accountBalance - amount;
        _totalSupply -= amount;
        emit Transfer(account, address(0), amount);
    }

    /// @notice Returns the balance of an account.
    /// @param account The account to check.
    /// @return The balance of the account.
    function balanceOf(address account) public view returns (uint256) {
        return _balances[account];
    }

    /// @notice Returns the total supply.
    /// @return The total supply.
    function totalSupply() public view returns (uint256) {
        return _totalSupply;
    }

    /// @notice Returns the allowance.
    /// @param owner The owner of the tokens.
    /// @param spender The spender of the tokens.
    /// @return The allowance.
    function allowance(address owner, address spender) public view returns (uint256) {
        return _allowances[owner][spender];
    }

    /// @notice Approve spender to spend tokens.
    /// @param spender The spender of the tokens.
    /// @param amount The amount to approve.
    /// @return True if successful.
    function approve(address spender, uint256 amount) public returns (bool) {
        _approve(msg.sender, spender, amount);
        return true;
    }

    /// @notice Transfer tokens.
    /// @param to The recipient of the tokens.
    /// @param amount The amount to transfer.
    /// @return True if successful.
    function transfer(address to, uint256 amount) public returns (bool) {
        _transfer(msg.sender, to, amount);
        return true;
    }

    /// @notice Transfer tokens from one account to another.
    /// @param from The sender of the tokens.
    /// @param to The recipient of the tokens.
    /// @param amount The amount to transfer.
    /// @return True if successful.
    function transferFrom(address from, address to, uint256 amount) public returns (bool) {
        _spendAllowance(from, msg.sender, amount);
        _transfer(from, to, amount);
        return true;
    }

    /// @notice Internal transfer function.
    /// @param from The sender of the tokens.
    /// @param to The recipient of the tokens.
    /// @param amount The amount to transfer.
    function _transfer(address from, address to, uint256 amount) internal {
        if (from == address(0)) revert ERC20InvalidSender(address(0));
        if (to == address(0)) revert ERC20InvalidReceiver(address(0));
        uint256 fromBalance = _balances[from];
        if (fromBalance < amount) revert ERC20InsufficientBalance(from, fromBalance, amount);
        _balances[from] = fromBalance - amount;
        _balances[to] += amount;
        emit Transfer(from, to, amount);
    }

    /// @notice Returns the name of the token.
    /// @return The name of the token.
    function name() public view returns (string memory) {
        return _name_;
    }

    /// @notice Returns the symbol of the token.
    /// @return The symbol of the token.
    function symbol() public view returns (string memory) {
        return _symbol_;
    }

    /// @notice Error for insufficient balance.
    error ERC20InsufficientBalance(address sender, uint256 balance, uint256 needed);

    /// @notice Error for insufficient allowance.
    error ERC20InsufficientAllowance(address spender, uint256 allowance, uint256 needed);

    /// @notice Error for invalid approver.
    error ERC20InvalidApprover(address approver);

    /// @notice Error for invalid spender.
    error ERC20InvalidSpender(address spender);

    /// @notice Error for invalid receiver.
    error ERC20InvalidReceiver(address receiver);

    /// @notice Error for invalid sender.
    error ERC20InvalidSender(address sender);

    /// @notice Thrown when a required address is zero.
    error ZeroAddress();

    /// @notice Thrown when trying to work with zero assets
    error ZeroAssets();

    /// @notice Thrown when trying to work with zero shares
    error ZeroShares();

    /// @notice Address mismatch between aToken and asset
    error AddressMismatch();

    /// @notice Thrown when deposit exceeds max deposit
    error ERC4626ExceededMaxDeposit(address receiver, uint256 assets, uint256 max);

    /// @notice Thrown when mint exceeds max mint
    error ERC4626ExceededMaxMint(address receiver, uint256 shares, uint256 max);

    /// @notice Thrown when withdraw exceeds max withdraw
    error ERC4626ExceededMaxWithdraw(address owner, uint256 assets, uint256 max);

    /// @notice Thrown when redeem exceeds max redeem
    error ERC4626ExceededMaxRedeem(address owner, uint256 shares, uint256 max);

    /// @notice Thrown when caller is not authorized
    error AccessControlUnauthorizedAccount(address account, bytes32 neededRole);

    /// @notice Modifier to prevent reentrancy.
    modifier nonReentrant() {
        require(!_entered, "ReentrancyGuard: reentrant call");
        _entered = true;
        _;
        _entered = false;
    }

    /// @notice Storage for reentrancy guard.
    bool private _entered;

    /// @notice Interface for ERC20 tokens.
    interface IERC20 {
        function totalSupply() external view returns (uint256);
        function balanceOf(address account) external view returns (uint256);
        function transfer(address recipient, uint256 amount) external returns (bool);
        function allowance(address owner, address spender) external view returns (uint256);
        function approve(address spender, uint256 amount) external returns (bool);
        function transferFrom(address sender, address recipient, uint256 amount) external returns (bool);
        function decimals() external view returns (uint8);
        function safeTransferFrom(address from, address to, uint256 amount) external;
        function forceApprove(address spender, uint256 amount) external;
    }

    /// @notice Interface for Aave Pool.
    interface IPool {
        function supply(address asset, uint256 amount, address onBehalfOf, uint16 referralCode) external;
        function withdraw(address asset, uint256 amount, address to) external returns (uint256);
        function getReserveData(address asset) external view returns (DataTypes.ReserveDataLegacy memory);
    }

    /// @notice DataTypes library.
    library DataTypes {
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
    }
}