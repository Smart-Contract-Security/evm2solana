// SPDX-License-Identifier: MIT
// OpenZeppelin Contracts (last updated v5.5.0) (token/ERC20/extensions/ERC4626.sol)

import { ERC20Upgradeable } from "../ERC20Upgradeable.sol";

abstract contract ERC4626Upgradeable is ERC20Upgradeable {
    struct ERC4626Storage {
        address _asset;
        uint8 _underlyingDecimals;
    }

    bytes32 private constant ERC4626StorageLocation =
        0x0773e532dfede91f04b12a73d3d2acd361424f41f76b4fb79f090161e36b4e00;

    function _getERC4626Storage() private pure returns (ERC4626Storage storage $) {
        bytes32 slot = ERC4626StorageLocation;
        assembly {
            $.slot := slot
        }
    }

    function __ERC4626_init(address asset_) internal {
        __ERC4626_init_unchained(asset_);
    }

    function __ERC4626_init_unchained(address asset_) internal {
        ERC4626Storage storage $ = _getERC4626Storage();
        $._underlyingDecimals = 18;
        $._asset = asset_;
    }

    function decimals() public view virtual override returns (uint8) {
        ERC4626Storage storage $ = _getERC4626Storage();
        return $._underlyingDecimals + _decimalsOffset();
    }

    function asset() public view virtual returns (address) {
        ERC4626Storage storage $ = _getERC4626Storage();
        return $._asset;
    }

    function totalAssets() public view virtual returns (uint256) {
        return 0;
    }

    function convertToShares(uint256 assets) public view virtual returns (uint256) {
        return _convertToShares(assets, 0);
    }

    function convertToAssets(uint256 shares) public view virtual returns (uint256) {
        return _convertToAssets(shares, 0);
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
        return _convertToShares(assets, 0);
    }

    function previewMint(uint256 shares) public view virtual returns (uint256) {
        return _convertToAssets(shares, 1);
    }

    function previewWithdraw(uint256 assets) public view virtual returns (uint256) {
        return _convertToShares(assets, 1);
    }

    function previewRedeem(uint256 shares) public view virtual returns (uint256) {
        return _convertToAssets(shares, 0);
    }

    function deposit(uint256 assets, address receiver) public virtual returns (uint256) {
        uint256 maxAssets = maxDeposit(receiver);
        if (assets > maxAssets) {
            revert("ERC4626ExceededMaxDeposit");
        }

        uint256 shares = previewDeposit(assets);
        _deposit(_msgSender(), receiver, assets, shares);

        return shares;
    }

    function mint(uint256 shares, address receiver) public virtual returns (uint256) {
        uint256 maxShares = maxMint(receiver);
        if (shares > maxShares) {
            revert("ERC4626ExceededMaxMint");
        }

        uint256 assets = previewMint(shares);
        _deposit(_msgSender(), receiver, assets, shares);

        return assets;
    }

    function withdraw(uint256 assets, address receiver, address owner) public virtual returns (uint256) {
        uint256 maxAssets = maxWithdraw(owner);
        if (assets > maxAssets) {
            revert("ERC4626ExceededMaxWithdraw");
        }

        uint256 shares = previewWithdraw(assets);
        _withdraw(_msgSender(), receiver, owner, assets, shares);

        return shares;
    }

    function redeem(uint256 shares, address receiver, address owner) public virtual returns (uint256) {
        uint256 maxShares = maxRedeem(owner);
        if (shares > maxShares) {
            revert("ERC4626ExceededMaxRedeem");
        }

        uint256 assets = previewRedeem(shares);
        _withdraw(_msgSender(), receiver, owner, assets, shares);

        return assets;
    }

    function _convertToShares(uint256 assets, uint256 rounding) internal view virtual returns (uint256) {
        uint256 totalSupply = totalSupply() + 10 ** _decimalsOffset();
        uint256 totalAssetsValue = totalAssets() + 1;
        if (totalAssetsValue == 0) {
            return 0;
        }
        uint256 result = assets * totalSupply / totalAssetsValue;
        if (rounding == 1 && assets * totalSupply % totalAssetsValue != 0) {
            result += 1;
        }
        return result;
    }

    function _convertToAssets(uint256 shares, uint256 rounding) internal view virtual returns (uint256) {
        uint256 totalSupply = totalSupply() + 10 ** _decimalsOffset();
        uint256 totalAssetsValue = totalAssets() + 1;
        if (totalSupply == 0) {
            return 0;
        }
        uint256 result = shares * totalAssetsValue / totalSupply;
        if (rounding == 1 && shares * totalAssetsValue % totalSupply != 0) {
            result += 1;
        }
        return result;
    }

    function _deposit(address caller, address receiver, uint256 assets, uint256 shares) internal virtual {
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

        emit Withdraw(caller, receiver, owner, assets, shares);
    }

    function _decimalsOffset() internal view virtual returns (uint8) {
        return 0;
    }

    event Deposit(address indexed caller, address indexed receiver, uint256 assets, uint256 shares);
    event Withdraw(address indexed caller, address indexed receiver, address indexed owner, uint256 assets, uint256 shares);
}