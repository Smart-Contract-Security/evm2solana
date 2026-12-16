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
        require(token.transfer(to, value), "SafeERC20: transfer failed");
    }

    function safeTransferFrom(IERC20 token, address from, address to, uint256 value) internal {
        require(token.transferFrom(from, to, value), "SafeERC20: transferFrom failed");
    }
}

contract ReentrancyGuard {
    uint256 private _status;

    constructor() {
        _status = 1;
    }

    modifier nonReentrant() {
        require(_status != 2, "ReentrancyGuard: reentrant call");
        _status = 2;
        _;
        _status = 1;
    }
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

@program_id("BaseStrategy11111111111111111111111111111111")
abstract contract BaseStrategy is ReentrancyGuard {
    using SafeERC20 for IERC20;

    bytes32 public immutable STRATEGY_VERSION_HASH;

    address public immutable underlyingAssetAddr;

    address public immutable vaultAddr;

    event Deposited(uint256 amount);
    event Withdrawn(uint256 requested, uint256 withdrawn);
    event EmergencyWithdrawn(uint256 withdrawn);

    modifier onlyVault() {
        require(tx.accounts[0].key == vaultAddr, "NotVault");
        _;
    }

    constructor(address vault_, address asset_, bytes32 strategyVersionHash_) {
        require(vault_ != address(0), "ZeroAddress");
        require(asset_ != address(0), "ZeroAddress");
        require(strategyVersionHash_ != bytes32(0), "ZeroAmount");
        vaultAddr = vault_;
        underlyingAssetAddr = asset_;
        STRATEGY_VERSION_HASH = strategyVersionHash_;
    }

    function getUnderlyingAsset() internal view returns (IERC20) {
        return IERC20(underlyingAssetAddr);
    }

    function vault() external view returns (address) {
        return vaultAddr;
    }

    function asset() external view returns (address) {
        return underlyingAssetAddr;
    }

    function withdrawalDelay() external view virtual returns (uint256) {
        return 0;
    }

    function balanceOf() external view virtual returns (uint256);

    function currentAPY() external view virtual returns (uint256);

    function harvestable() external view virtual returns (uint256);

    function deposit(uint256 amount) external onlyVault nonReentrant {
        require(amount > 0, "ZeroAmount");
        getUnderlyingAsset().safeTransferFrom(vaultAddr, address(this), amount);
        _deposit(amount);
        emit Deposited(amount);
    }

    function withdraw(uint256 amount)
        external
        onlyVault
        nonReentrant
        returns (uint256 withdrawn)
    {
        require(amount > 0, "ZeroAmount");
        withdrawn = _withdraw(amount);
        if (withdrawn > 0) {
            getUnderlyingAsset().safeTransfer(vaultAddr, withdrawn);
        }
        emit Withdrawn(amount, withdrawn);
    }

    function emergencyWithdraw()
        external
        onlyVault
        nonReentrant
        returns (uint256 withdrawn)
    {
        withdrawn = _emergencyWithdraw();
        if (withdrawn > 0) {
            getUnderlyingAsset().safeTransfer(vaultAddr, withdrawn);
        }
        emit EmergencyWithdrawn(withdrawn);
    }

    function _deposit(uint256 amount) internal virtual;

    function _withdraw(uint256 amount) internal virtual returns (uint256 withdrawn);

    function _emergencyWithdraw() internal virtual returns (uint256 withdrawn);
}