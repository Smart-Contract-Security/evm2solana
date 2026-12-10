// SPDX-License-Identifier: MIT
pragma solidity ^0.8.28;

interface IERC20 {
    function totalSupply() external view returns (uint256);
    function balanceOf(address account) external view returns (uint256);
    function transfer(address to, uint256 amount) external returns (bool);
    function allowance(address owner, address spender) external view returns (uint256);
    function approve(address spender, uint256 amount) external returns (bool);
    function transferFrom(address from, address to, uint256 amount) external returns (bool);
}

library SafeERC20 {
    function safeTransfer(IERC20 token, address to, uint256 value) internal {
        (bool success, bytes memory data) = address(token).call(
            abi.encodeWithSelector(token.transfer.selector, to, value)
        );
        require(success && (data.length == 0 || abi.decode(data, (bool))), "SafeERC20: transfer failed");
    }

    function safeTransferFrom(IERC20 token, address from, address to, uint256 value) internal {
        (bool success, bytes memory data) = address(token).call(
            abi.encodeWithSelector(token.transferFrom.selector, from, to, value)
        );
        require(success && (data.length == 0 || abi.decode(data, (bool))), "SafeERC20: transferFrom failed");
    }
}

library Errors {
    error NotVault();
    error ZeroAddress();
    error ZeroAmount();
}

interface IStrategy {
    function vault() external view returns (address);
    function asset() external view returns (address);
    function withdrawalDelay() external view returns (uint256);
    function balanceOf() external view returns (uint256);
    function currentAPY() external view returns (uint256);
    function harvestable() external view returns (uint256);
    function deposit(uint256 amount) external;
    function withdraw(uint256 amount) external returns (uint256 withdrawn);
    function emergencyWithdraw() external returns (uint256 withdrawn);
}

abstract contract BaseStrategy is IStrategy {
    using SafeERC20 for IERC20;

    bytes32 public immutable STRATEGY_VERSION_HASH;
    IERC20 public immutable underlyingAsset;
    address public immutable override vault;

    bool private _reentrancyGuardEntered;

    event Deposited(uint256 amount);
    event Withdrawn(uint256 requested, uint256 withdrawn);
    event EmergencyWithdrawn(uint256 withdrawn);

    modifier onlyVault() {
        if (msg.sender != vault) revert Errors.NotVault();
        _;
    }

    modifier nonReentrant() {
        require(!_reentrancyGuardEntered, "ReentrancyGuard: reentrant call");
        _reentrancyGuardEntered = true;
        _;
        _reentrancyGuardEntered = false;
    }

    constructor(address vault_, address asset_, bytes32 strategyVersionHash_) {
        if (vault_ == address(0)) revert Errors.ZeroAddress();
        if (asset_ == address(0)) revert Errors.ZeroAddress();
        if (strategyVersionHash_ == bytes32(0)) revert Errors.ZeroAmount();
        vault = vault_;
        underlyingAsset = IERC20(asset_);
        STRATEGY_VERSION_HASH = strategyVersionHash_;
    }

    function asset() external view override returns (address) {
        return address(underlyingAsset);
    }

    function withdrawalDelay() external view virtual override returns (uint256) {
        return 0;
    }

    function balanceOf() external view virtual override returns (uint256);

    function currentAPY() external view virtual override returns (uint256);

    function harvestable() external view virtual override returns (uint256);

    function deposit(uint256 amount) external override onlyVault nonReentrant {
        if (amount == 0) revert Errors.ZeroAmount();
        underlyingAsset.safeTransferFrom(vault, address(this), amount);
        _deposit(amount);
        emit Deposited(amount);
    }

    function withdraw(uint256 amount)
        external
        override
        onlyVault
        nonReentrant
        returns (uint256 withdrawn)
    {
        if (amount == 0) revert Errors.ZeroAmount();
        withdrawn = _withdraw(amount);
        if (withdrawn > 0) {
            underlyingAsset.safeTransfer(vault, withdrawn);
        }
        emit Withdrawn(amount, withdrawn);
    }

    function emergencyWithdraw()
        external
        override
        onlyVault
        nonReentrant
        returns (uint256 withdrawn)
    {
        withdrawn = _emergencyWithdraw();
        if (withdrawn > 0) {
            underlyingAsset.safeTransfer(vault, withdrawn);
        }
        emit EmergencyWithdrawn(withdrawn);
    }

    function _deposit(uint256 amount) internal virtual;

    function _withdraw(uint256 amount) internal virtual returns (uint256 withdrawn);

    function _emergencyWithdraw() internal virtual returns (uint256 withdrawn);
}