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
        bool success = token.transfer(to, value);
        require(success, "SafeERC20: ERC20 operation did not succeed");
    }

    function safeTransferFrom(address tokenAddr, address from, address to, uint256 value) internal {
        IERC20 token = IERC20(tokenAddr);
        bool success = token.transferFrom(from, to, value);
        require(success, "SafeERC20: ERC20 operation did not succeed");
    }

    function safeApprove(address tokenAddr, address spender, uint256 value) internal {
        IERC20 token = IERC20(tokenAddr);
        require(
            (value == 0) || (token.allowance(address(this), spender) == 0),
            "SafeERC20: approve from non-zero to non-zero allowance"
        );
        bool success = token.approve(spender, value);
        require(success, "SafeERC20: ERC20 operation did not succeed");
    }

    function safeIncreaseAllowance(address tokenAddr, address spender, uint256 value) internal {
        IERC20 token = IERC20(tokenAddr);
        uint256 oldAllowance = token.allowance(address(this), spender);
        bool success = token.approve(spender, oldAllowance + value);
        require(success, "SafeERC20: ERC20 operation did not succeed");
    }

    function safeDecreaseAllowance(address tokenAddr, address spender, uint256 value) internal {
        IERC20 token = IERC20(tokenAddr);
        unchecked {
            uint256 oldAllowance = token.allowance(address(this), spender);
            require(oldAllowance >= value, "SafeERC20: decreased allowance below zero");
            bool success = token.approve(spender, oldAllowance - value);
            require(success, "SafeERC20: ERC20 operation did not succeed");
        }
    }

    function forceApprove(address tokenAddr, address spender, uint256 value) internal {
        IERC20 token = IERC20(tokenAddr);
        if (!token.approve(spender, value)) {
            bool resetSuccess = token.approve(spender, 0);
            require(resetSuccess, "SafeERC20: ERC20 operation did not succeed");
            bool retrySuccess = token.approve(spender, value);
            require(retrySuccess, "SafeERC20: ERC20 operation did not succeed");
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
}