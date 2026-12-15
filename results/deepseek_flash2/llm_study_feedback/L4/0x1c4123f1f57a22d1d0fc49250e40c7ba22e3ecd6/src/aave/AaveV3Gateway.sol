// SPDX-License-Identifier: Unlicense
// All Rights Reserved © Yield
pragma solidity ^0.8.30;

// Libraries
import { SafeERC20 } from "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";

// Interfaces
import { IERC20 } from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import { IPool } from "src/aave/interfaces/IPool.sol";
import { DataTypes } from "src/aave/interfaces/DataTypes.sol";

/// @title AaveV3Gateway
/// @notice ERC-4626 wrapper that routes deposits into Aave V3 and sources withdrawals from Aave V3 liquidity.
/// @dev
/// - Shares represent a pro-rata claim on this contract's aToken balance (see {totalAssets}).
/// - On deposit/mint, assets are first deposited into the ERC-4626 vault, then supplied to Aave via {IPool.supply}.
/// - On withdraw/redeem, shares are burned in the ERC-4626 vault, then assets are pulled from Aave via {IPool.withdraw}
///   and transferred to the receiver.
/// - maxDeposit/maxMint enforce Aave reserve status (active, not frozen, not paused) and the supply cap when set.
/// - maxWithdraw/maxRedeem additionally account for currently available underlying liquidity in the aToken contract.
/// - Uses {ReentrancyGuard} for Solana compatibility.
/// - Not upgradeable on Solana; constructor initializes state directly.
contract AaveV3Gateway {
    using SafeERC20 for IERC20;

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

    /// @notice Token name
    string private _name;

    /// @notice Token symbol
    string private _symbol;

    /// @notice Total supply of shares
    uint256 private _totalSupply;

    /// @notice Balance of shares per address
    mapping(address => uint256) private _balances;

    /// @notice Allowance of shares per owner/spender
    mapping(address => mapping(address => uint256)) private _allowances;

    /// @notice Reentrancy guard state
    uint256 private _locked;

    /// @notice Role-based access control state
    mapping(bytes32 => mapping(address => bool)) private _roles;

    /// @notice Event emitted when refferral code is updated.
    /// @param newReferralCode The new referral code.
    event ReferralCodeUpdated(uint16 newReferralCode);

    /// @notice Thrown when a required address is zero.
    error ZeroAddress();

    /// @notice Thrown when trying to work with zero assets
    error ZeroAssets();

    /// @notice Thrown when trying to work with zero shares
    error ZeroShares();

    /// @notice Address mismatch between aToken and asset
    error AddressMismatch();

    /// @notice Thrown when deposit exceeds max
    error ERC4626ExceededMaxDeposit(address receiver, uint256 assets, uint256 max);

    /// @notice Thrown when mint exceeds max
    error ERC4626ExceededMaxMint(address receiver, uint256 shares, uint256 max);

    /// @notice Thrown when withdraw exceeds max
    error ERC4626ExceededMaxWithdraw(address owner, uint256 assets, uint256 max);

    /// @notice Thrown when redeem exceeds max
    error ERC4626ExceededMaxRedeem(address owner, uint256 shares, uint256 max);

    /// @notice Thrown when allowance is insufficient.
    error ERC20InsufficientAllowance(address spender, uint256 allowance, uint256 needed);

    /// @notice Emitted when assets are deposited.
    event Deposit(address indexed sender, address indexed owner, uint256 assets, uint256 shares);

    /// @notice Emitted when assets are withdrawn.
    event Withdraw(address indexed sender, address indexed receiver, address indexed owner, uint256 assets, uint256 shares);

    /// @notice Emitted when tokens are transferred.
    event Transfer(address indexed from, address indexed to, uint256 value);

    /// @notice Emitted when an allowance is set.
    event Approval(address indexed owner, address indexed spender, uint256 value);

    /// @notice Initializes the ERC-4626 vault wrapper.
    /// @dev
    /// - Initializes ERC20 name/symbol, ERC4626 underlying asset, and AccessControl.
    /// - Grants {DEFAULT_ADMIN_ROLE} to specified initial admin
    /// - Stores the Aave `referralCode` used on supply operations.
    /// @param _asset The underlying ERC20 asset deposited into Aave.
    /// @param _name ERC20 share token name.
    /// @param _symbol ERC20 share token symbol.
    /// @param _pool Aave pool address.
    /// @param _aToken Aave aToken address.
    /// @param _admin Address to be granted {DEFAULT_ADMIN_ROLE}.
    /// @param _referralCode Aave referral code forwarded to {IPool.supply}.
    constructor(
        address _asset,
        string memory _name,
        string memory _symbol,
        address _pool,
        address _aToken,
        address _admin,
        uint16 _referralCode
    ) {
        if (_admin == address(0)) revert ZeroAddress();
        _roles[DEFAULT_ADMIN_ROLE][_admin] = true;

        // setup pool
        if (_pool == address(0)) revert ZeroAddress();
        pool = _pool;

        // setup aToken
        if (_aToken == address(0)) revert ZeroAddress();
        DataTypes.ReserveDataLegacy memory rd = IPool(_pool).getReserveData(_asset);
        if (rd.aTokenAddress != _aToken) revert AddressMismatch();
        aToken = _aToken;
        _asset = _asset;
        referralCode = _referralCode;
        _name = _name;
        _symbol = _symbol;
        _locked = 1;
    }

    /// @notice Returns the underlying asset address.
    /// @return The underlying asset address.
    function asset() public view returns (address) {
        return _asset;
    }

    /// @notice Returns the number of decimals used by the share token.
    /// @return The number of decimals.
    function decimals() public view returns (uint8) {
        return IERC20(_asset).decimals();
    }

    /// @notice Returns the name of the token.
    /// @return The token name.
    function name() public view returns (string memory) {
        return _name;
    }

    /// @notice Returns the symbol of the token.
    /// @return The token symbol.
    function symbol() public view returns (string memory) {
        return _symbol;
    }

    /// @notice Returns the total supply of shares.
    /// @return The total supply.
    function totalSupply() public view returns (uint256) {
        return _totalSupply;
    }

    /// @notice Returns the balance of shares for an account.
    /// @param account The account address.
    /// @return The balance.
    function balanceOf(address account) public view returns (uint256) {
        return _balances[account];
    }

    /// @notice Returns the allowance of shares for a spender.
    /// @param owner The owner address.
    /// @param spender The spender address.
    /// @return The allowance.
    function allowance(address owner, address spender) public view returns (uint256) {
        return _allowances[owner][spender];
    }

    /// @notice Approves a spender to spend shares.
    /// @param spender The spender address.
    /// @param value The amount to approve.
    /// @return True if successful.
    function approve(address spender, uint256 value) public returns (bool) {
        _approve(msg.sender, spender, value);
        return true;
    }

    /// @notice Transfers shares to another account.
    /// @param to The recipient address.
    /// @param value The amount to transfer.
    /// @return True if successful.
    function transfer(address to, uint256 value) public returns (bool) {
        _transfer(msg.sender, to, value);
        return true;
    }

    /// @notice Transfers shares from one account to another.
    /// @param from The sender address.
    /// @param to The recipient address.
    /// @param value The amount to transfer.
    /// @return True if successful.
    function transferFrom(address from, address to, uint256 value) public returns (bool) {
        uint256 currentAllowance = _allowances[from][msg.sender];
        if (currentAllowance != type(uint256).max) {
            if (currentAllowance < value) revert ERC20InsufficientAllowance(msg.sender, currentAllowance, value);
            _approve(from, msg.sender, currentAllowance - value);
        }
        _transfer(from, to, value);
        return true;
    }

    /// @notice Checks if an account has a role.
    /// @param role The role identifier.
    /// @param account The account address.
    /// @return True if the account has the role.
    function hasRole(bytes32 role, address account) public view returns (bool) {
        return _roles[role][account];
    }

    /// @notice Modifier to check if caller has a role.
    /// @param role The role identifier.
    modifier onlyRole(bytes32 role) {
        require(_roles[role][msg.sender], "AccessControl: caller is missing role");
        _;
    }

    /// @notice Modifier to prevent reentrancy.
    modifier nonReentrant() {
        require(_locked == 1, "ReentrancyGuard: reentrant call");
        _locked = 2;
        _;
        _locked = 1;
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

    /// @notice Converts shares to assets.
    /// @param shares Amount of shares.
    /// @return Amount of assets.
    function convertToAssets(uint256 shares) public view returns (uint256) {
        uint256 supply = totalSupply();
        return supply == 0 ? shares : (shares * totalAssets()) / supply;
    }

    /// @notice Converts assets to shares.
    /// @param assets Amount of assets.
    /// @return Amount of shares.
    function convertToShares(uint256 assets) public view returns (uint256) {
        uint256 supply = totalSupply();
        uint256 totalAssets_ = totalAssets();
        return supply == 0 || totalAssets_ == 0 ? assets : (assets * supply) / totalAssets_;
    }

    /// @notice Preview the amount of shares received for a deposit.
    /// @param assets Amount of assets.
    /// @return Amount of shares.
    function previewDeposit(uint256 assets) public view returns (uint256) {
        return convertToShares(assets);
    }

    /// @notice Preview the amount of assets needed for a mint.
    /// @param shares Amount of shares.
    /// @return Amount of assets.
    function previewMint(uint256 shares) public view returns (uint256) {
        uint256 supply = totalSupply();
        uint256 totalAssets_ = totalAssets();
        return supply == 0 ? shares : (shares * totalAssets_) / supply;
    }

    /// @notice Preview the amount of shares burned for a withdrawal.
    /// @param assets Amount of assets.
    /// @return Amount of shares.
    function previewWithdraw(uint256 assets) public view returns (uint256) {
        uint256 supply = totalSupply();
        uint256 totalAssets_ = totalAssets();
        return supply == 0 || totalAssets_ == 0 ? assets : (assets * supply) / totalAssets_;
    }

    /// @notice Preview the amount of assets received for a redemption.
    /// @param shares Amount of shares.
    /// @return Amount of assets.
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
        _mint(_receiver, shares);
        IERC20(asset()).safeTransferFrom(msg.sender, address(this), _assets);
        IERC20(asset()).forceApprove(pool, _assets);
        IPool(pool).supply(asset(), _assets, address(this), referralCode);
        emit Deposit(msg.sender, _receiver, _assets, shares);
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
        _mint(_receiver, _shares);
        IERC20(asset()).safeTransferFrom(msg.sender, address(this), assets);
        IERC20(asset()).forceApprove(pool, assets);
        IPool(pool).supply(asset(), assets, address(this), referralCode);
        emit Deposit(msg.sender, _receiver, assets, _shares);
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

    /// @notice Internal function to spend allowance.
    /// @param owner Address of the owner.
    /// @param spender Address of the spender.
    /// @param amount Amount to spend.
    function _spendAllowance(address owner, address spender, uint256 amount) internal {
        uint256 currentAllowance = allowance(owner, spender);
        if (currentAllowance != type(uint256).max) {
            if (currentAllowance < amount) revert ERC20InsufficientAllowance(spender, currentAllowance, amount);
            _approve(owner, spender, currentAllowance - amount);
        }
    }

    /// @notice Internal function to approve an allowance.
    /// @param owner Address of the owner.
    /// @param spender Address of the spender.
    /// @param value Amount to approve.
    function _approve(address owner, address spender, uint256 value) internal {
        _allowances[owner][spender] = value;
        emit Approval(owner, spender, value);
    }

    /// @notice Internal function to transfer tokens.
    /// @param from Address of the sender.
    /// @param to Address of the recipient.
    /// @param value Amount to transfer.
    function _transfer(address from, address to, uint256 value) internal {
        if (from == address(0)) revert ZeroAddress();
        if (to == address(0)) revert ZeroAddress();
        uint256 fromBalance = _balances[from];
        if (fromBalance < value) revert ERC20InsufficientAllowance(from, fromBalance, value);
        _balances[from] = fromBalance - value;
        _balances[to] += value;
        emit Transfer(from, to, value);
    }

    /// @notice Internal function to mint tokens.
    /// @param to Address of the recipient.
    /// @param value Amount to mint.
    function _mint(address to, uint256 value) internal {
        if (to == address(0)) revert ZeroAddress();
        _totalSupply += value;
        _balances[to] += value;
        emit Transfer(address(0), to, value);
    }

    /// @notice Internal function to burn tokens.
    /// @param from Address of the owner.
    /// @param value Amount to burn.
    function _burn(address from, uint256 value) internal {
        if (from == address(0)) revert ZeroAddress();
        uint256 fromBalance = _balances[from];
        if (fromBalance < value) revert ERC20InsufficientAllowance(from, fromBalance, value);
        _balances[from] = fromBalance - value;
        _totalSupply -= value;
        emit Transfer(from, address(0), value);
    }
}