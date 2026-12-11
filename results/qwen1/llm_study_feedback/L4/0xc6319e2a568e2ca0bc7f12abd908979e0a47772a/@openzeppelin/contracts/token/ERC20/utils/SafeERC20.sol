// SPDX-License-Identifier: MIT
// OpenZeppelin Contracts (last updated v5.0.0) (token/ERC20/utils/SafeERC20.sol)

pragma solidity ^0.8.20;

interface IERC20 {
    function transfer(address to, uint256 value) external returns (bool);
    function transferFrom(address from, address to, uint256 value) external returns (bool);
    function approve(address spender, uint256 value) external returns (bool);
    function allowance(address owner, address spender) external view returns (uint256);
}

interface IERC20Permit {
    function permit(address owner, address spender, uint256 value, uint256 deadline, uint8 v, bytes32 r, bytes32 s) external;
}

library SafeERC20 {
    error SafeERC20FailedOperation(address token);
    error SafeERC20FailedDecreaseAllowance(address spender, uint256 currentAllowance, uint256 requestedDecrease);

    function safeTransfer(address tokenAddr, address to, uint256 value) internal {
        IERC20 token = IERC20(tokenAddr);
        if (!token.transfer(to, value)) {
            revert SafeERC20FailedOperation(tokenAddr);
        }
    }

    function safeTransferFrom(address tokenAddr, address from, address to, uint256 value) internal {
        IERC20 token = IERC20(tokenAddr);
        if (!token.transferFrom(from, to, value)) {
            revert SafeERC20FailedOperation(tokenAddr);
        }
    }

    function safeIncreaseAllowance(address tokenAddr, address spender, uint256 value) internal {
        IERC20 token = IERC20(tokenAddr);
        uint256 oldAllowance = token.allowance(address(this), spender);
        forceApprove(tokenAddr, spender, oldAllowance + value);
    }

    function safeDecreaseAllowance(address tokenAddr, address spender, uint256 requestedDecrease) internal {
        unchecked {
            IERC20 token = IERC20(tokenAddr);
            uint256 currentAllowance = token.allowance(address(this), spender);
            if (currentAllowance < requestedDecrease) {
                revert SafeERC20FailedDecreaseAllowance(spender, currentAllowance, requestedDecrease);
            }
            forceApprove(tokenAddr, spender, currentAllowance - requestedDecrease);
        }
    }

    function forceApprove(address tokenAddr, address spender, uint256 value) internal {
        IERC20 token = IERC20(tokenAddr);
        if (!token.approve(spender, value)) {
            if (!token.approve(spender, 0)) {
                revert SafeERC20FailedOperation(tokenAddr);
            }
            if (!token.approve(spender, value)) {
                revert SafeERC20FailedOperation(tokenAddr);
            }
        }
    }
}