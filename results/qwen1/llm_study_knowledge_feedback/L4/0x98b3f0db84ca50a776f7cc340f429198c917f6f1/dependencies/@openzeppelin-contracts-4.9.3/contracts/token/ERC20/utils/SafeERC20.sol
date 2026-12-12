// SPDX-License-Identifier: MIT

import "solana";

interface IERC20 {
    function transfer(address to, uint64 value) external returns (bool);
    function transferFrom(address from, address to, uint64 value) external returns (bool);
    function approve(address spender, uint64 value) external returns (bool);
    function allowance(address owner, address spender) external view returns (uint64);
}

interface IERC20Permit {
    function nonces(address owner) external view returns (uint64);
    function permit(address owner, address spender, uint64 value, uint64 deadline, uint8 v, bytes32 r, bytes32 s) external;
}

library SafeERC20 {
    function safeTransfer(IERC20 token, address to, uint64 value) internal {
        bool success = token.transfer(to, value);
        require(success);
    }

    function safeTransferFrom(IERC20 token, address from, address to, uint64 value) internal {
        bool success = token.transferFrom(from, to, value);
        require(success);
    }

    function safeApprove(IERC20 token, address spender, uint64 value) internal {
        require(
            (value == 0) || (token.allowance(tx.accounts.dataAccount.key, spender) == 0)
        );
        bool success = token.approve(spender, value);
        require(success);
    }

    function safeIncreaseAllowance(IERC20 token, address spender, uint64 value) internal {
        uint64 oldAllowance = token.allowance(tx.accounts.dataAccount.key, spender);
        bool success = token.approve(spender, oldAllowance + value);
        require(success);
    }

    function safeDecreaseAllowance(IERC20 token, address spender, uint64 value) internal {
        uint64 oldAllowance = token.allowance(tx.accounts.dataAccount.key, spender);
        require(oldAllowance >= value);
        bool success = token.approve(spender, oldAllowance - value);
        require(success);
    }

    function forceApprove(IERC20 token, address spender, uint64 value) internal {
        bool success = token.approve(spender, value);
        if (!success) {
            token.approve(spender, 0);
            token.approve(spender, value);
        }
    }

    function safePermit(
        IERC20Permit token,
        address owner,
        address spender,
        uint64 value,
        uint64 deadline,
        uint8 v,
        bytes32 r,
        bytes32 s
    ) internal {
        uint64 nonceBefore = token.nonces(owner);
        token.permit(owner, spender, value, deadline, v, r, s);
        uint64 nonceAfter = token.nonces(owner);
        require(nonceAfter == nonceBefore + 1);
    }
}