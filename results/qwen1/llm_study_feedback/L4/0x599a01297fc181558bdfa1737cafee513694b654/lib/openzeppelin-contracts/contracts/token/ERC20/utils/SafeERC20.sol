// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

interface IERC20 {
    function transfer(address to, uint256 value) external returns (bool);
    function transferFrom(address from, address to, uint256 value) external returns (bool);
    function approve(address spender, uint256 value) external returns (bool);
    function allowance(address owner, address spender) external view returns (uint256);
}

interface IERC20Permit is IERC20 {
    function permit(address owner, address spender, uint256 value, uint256 deadline, uint8 v, bytes32 r, bytes32 s) external;
    function nonces(address owner) external view returns (uint256);
}

library SafeERC20 {
    function safeTransfer(address tokenAddr, address to, uint256 value) internal {
        IERC20 token = IERC20(tokenAddr);
        require(token.transfer(to, value), "SafeERC20: ERC20 operation did not succeed");
    }

    function safeTransferFrom(address tokenAddr, address from, address to, uint256 value) internal {
        IERC20 token = IERC20(tokenAddr);
        require(token.transferFrom(from, to, value), "SafeERC20: ERC20 operation did not succeed");
    }

    function safeApprove(address tokenAddr, address spender, uint256 value) internal {
        IERC20 token = IERC20(tokenAddr);
        require(
            (value == 0) || (token.allowance(address(this), spender) == 0),
            "SafeERC20: approve from non-zero to non-zero allowance"
        );
        require(token.approve(spender, value), "SafeERC20: ERC20 operation did not succeed");
    }

    function safeIncreaseAllowance(address tokenAddr, address spender, uint256 value) internal {
        IERC20 token = IERC20(tokenAddr);
        uint256 oldAllowance = token.allowance(address(this), spender);
        require(token.approve(spender, oldAllowance + value), "SafeERC20: ERC20 operation did not succeed");
    }

    function safeDecreaseAllowance(address tokenAddr, address spender, uint256 value) internal {
        IERC20 token = IERC20(tokenAddr);
        unchecked {
            uint256 oldAllowance = token.allowance(address(this), spender);
            require(oldAllowance >= value, "SafeERC20: decreased allowance below zero");
            require(token.approve(spender, oldAllowance - value), "SafeERC20: ERC20 operation did not succeed");
        }
    }

    function forceApprove(address tokenAddr, address spender, uint256 value) internal {
        if (!_tryApprove(tokenAddr, spender, value)) {
            IERC20 token = IERC20(tokenAddr);
            require(token.approve(spender, 0), "SafeERC20: ERC20 operation did not succeed");
            require(token.approve(spender, value), "SafeERC20: ERC20 operation did not succeed");
        }
    }

    function safePermit(
        address tokenAddr,
        address owner,
        address spender,
        uint256 value,
        uint256 deadline,
        uint8 v,
        bytes32 r,
        bytes32 s
    ) internal {
        IERC20Permit token = IERC20Permit(tokenAddr);
        uint256 nonceBefore = token.nonces(owner);
        token.permit(owner, spender, value, deadline, v, r, s);
        uint256 nonceAfter = token.nonces(owner);
        require(nonceAfter == nonceBefore + 1, "SafeERC20: permit did not succeed");
    }

    function _tryApprove(address tokenAddr, address spender, uint256 value) private returns (bool) {
        IERC20 token = IERC20(tokenAddr);
        try token.approve(spender, value) returns (bool success) {
            return success;
        } catch {
            return false;
        }
    }
}