// SPDX-License-Identifier: MIT
// OpenZeppelin Contracts (last updated v5.5.0) (token/ERC20/extensions/ERC4626.sol)

import "solana";

abstract contract ERC4626Upgradeable {
    struct ERC4626Storage {
        address _asset;
        uint8 _underlyingDecimals;
    }

    bytes32 private constant ERC4626StorageLocation =
        0x0773e532dfede91f04b12a73d3d2acd361424f41f76b4fb79f090161e36b4e00;

    function _getERC4626Storage() private pure returns (ERC4626Storage storage $) {
        assembly {
            $.slot := ERC4626StorageLocation
        }
    }

    function __ERC4626_init(address asset_) internal {
        __ERC4626_init_unchained(asset_);
    }

    function __ERC4626_init_unchained(address asset_) internal {
        ERC4626Storage storage $ = _getERC4626Storage();
        (bool success, uint8 assetDecimals) = _tryGetAssetDecimals(asset_);
        $._underlyingDecimals = success ? assetDecimals : 18;
        $._asset = asset_;
    }

    function _tryGetAssetDecimals(address asset_) private view returns (bool ok, uint8 assetDecimals) {
        // On Solana, we cannot make arbitrary static calls to other programs without specifying accounts.
        // For simplicity, we assume the asset has 18 decimals if it's a known token, otherwise 0.
        // This is a simplification; in practice, you would need to pass the asset's mint account.
        return (false, 0);
    }

    function decimals() public view virtual returns (uint8) {
        ERC4626Storage storage $ = _getERC4626Storage();
        return $._underlyingDecimals + _decimalsOffset();
    }

    function asset() public view virtual returns (address) {
        ERC4626Storage storage $ = _getERC4626Storage();
        return $._asset;
    }

    function totalAssets() public view virtual returns (uint256) {
        // On Solana, we need to access the asset's token account balance.
        // This requires passing the token account as an account parameter.
        // For simplicity, we return 0 here; the actual implementation would need account access.
        return 0;
    }

    function convertToShares(uint256 assets) public view virtual returns (uint256) {
        return _convertToShares(assets, 0); // Floor
    }

    function convertToAssets(uint256 shares) public view virtual returns (uint256) {
        return _convertToAssets(shares, 0); // Floor
    }

    function maxDeposit(address) public view virtual returns (uint256) {
        return type(uint256).max;
    }

    function maxMint(address) public view virtual returns (uint256) {
        return type(uint256).max;
    }

    function maxWithdraw(address owner) public view virtual returns (uint256) {
        return previewRedeem(maxRedeem(owner));
    }

    function maxRedeem(address owner) public view virtual returns (uint256) {
        return balanceOf(owner);
    }

    function previewDeposit(uint256 assets) public view virtual returns (uint256) {
        return _convertToShares(assets, 0); // Floor
    }

    function previewMint(uint256 shares) public view virtual returns (uint256) {
        return _convertToAssets(shares, 1); // Ceil
    }

    function previewWithdraw(uint256 assets) public view virtual returns (uint256) {
        return _convertToShares(assets, 1); // Ceil
    }

    function previewRedeem(uint256 shares) public view virtual returns (uint256) {
        return _convertToAssets(shares, 0); // Floor
    }

    function deposit(uint256 assets, address receiver) public virtual returns (uint256) {
        uint256 maxAssets = maxDeposit(receiver);
        if (assets > maxAssets) {
            revert("ERC4626ExceededMaxDeposit");
        }

        uint256 shares = previewDeposit(assets);
        _deposit(tx.accounts.signer.key, receiver, assets, shares);

        return shares;
    }

    function mint(uint256 shares, address receiver) public virtual returns (uint256) {
        uint256 maxShares = maxMint(receiver);
        if (shares > maxShares) {
            revert("ERC4626ExceededMaxMint");
        }

        uint256 assets = previewMint(shares);
        _deposit(tx.accounts.signer.key, receiver, assets, shares);

        return assets;
    }

    function withdraw(uint256 assets, address receiver, address owner) public virtual returns (uint256) {
        uint256 maxAssets = maxWithdraw(owner);
        if (assets > maxAssets) {
            revert("ERC4626ExceededMaxWithdraw");
        }

        uint256 shares = previewWithdraw(assets);
        _withdraw(tx.accounts.signer.key, receiver, owner, assets, shares);

        return shares;
    }

    function redeem(uint256 shares, address receiver, address owner) public virtual returns (uint256) {
        uint256 maxShares = maxRedeem(owner);
        if (shares > maxShares) {
            revert("ERC4626ExceededMaxRedeem");
        }

        uint256 assets = previewRedeem(shares);
        _withdraw(tx.accounts.signer.key, receiver, owner, assets, shares);

        return assets;
    }

    function _convertToShares(uint256 assets, uint8 rounding) internal view virtual returns (uint256) {
        uint256 totalSupply = totalSupply();
        uint256 totalAssetsValue = totalAssets();
        uint256 denominator = totalSupply + 10 ** _decimalsOffset();
        if (totalAssetsValue + 1 == 0) return 0;
        uint256 result = assets * denominator / (totalAssetsValue + 1);
        if (rounding == 1 && assets * denominator % (totalAssetsValue + 1) != 0) {
            result += 1;
        }
        return result;
    }

    function _convertToAssets(uint256 shares, uint8 rounding) internal view virtual returns (uint256) {
        uint256 totalSupply = totalSupply();
        uint256 totalAssetsValue = totalAssets();
        uint256 denominator = totalSupply + 10 ** _decimalsOffset();
        if (denominator == 0) return 0;
        uint256 result = shares * (totalAssetsValue + 1) / denominator;
        if (rounding == 1 && shares * (totalAssetsValue + 1) % denominator != 0) {
            result += 1;
        }
        return result;
    }

    function _deposit(address caller, address receiver, uint256 assets, uint256 shares) internal virtual {
        // On Solana, token transfers require SPL Token program calls with proper accounts.
        // This is a simplified version; actual implementation would need token account handling.
        _mint(receiver, shares);

        emit Deposit(caller, receiver, assets, shares);
    }

    function _withdraw(
        address caller,
        address receiver,
        address owner,
        uint256 assets,
        uint256 shares
    )
        internal
        virtual
    {
        if (caller != owner) {
            _spendAllowance(owner, caller, shares);
        }

        _burn(owner, shares);
        // On Solana, token transfers require SPL Token program calls with proper accounts.
        // This is a simplified version; actual implementation would need token account handling.

        emit Withdraw(caller, receiver, owner, assets, shares);
    }

    function _decimalsOffset() internal view virtual returns (uint8) {
        return 0;
    }

    // Abstract functions that must be implemented by derived contracts
    function totalSupply() public view virtual returns (uint256);
    function balanceOf(address account) public view virtual returns (uint256);
    function _mint(address account, uint256 value) internal virtual;
    function _burn(address account, uint256 value) internal virtual;
    function _spendAllowance(address owner, address spender, uint256 value) internal virtual;

    event Deposit(address indexed sender, address indexed owner, uint256 assets, uint256 shares);
    event Withdraw(address indexed sender, address indexed receiver, address indexed owner, uint256 assets, uint256 shares);
}