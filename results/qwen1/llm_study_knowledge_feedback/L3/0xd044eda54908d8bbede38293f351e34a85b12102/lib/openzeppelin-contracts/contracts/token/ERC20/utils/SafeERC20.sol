// SPDX-License-Identifier: MIT

interface IERC20 {
    function transfer(address to, uint64 value) external returns (bool);
    function transferFrom(address from, address to, uint64 value) external returns (bool);
    function approve(address spender, uint64 value) external returns (bool);
    function allowance(address owner, address spender) external view returns (uint64);
}

library SafeERC20 {
    function safeTransfer(address token, address to, uint64 value) internal {
        bool success = IERC20(token).transfer(to, value);
        require(success);
    }

    function safeTransferFrom(address token, address from, address to, uint64 value) internal {
        bool success = IERC20(token).transferFrom(from, to, value);
        require(success);
    }

    function safeIncreaseAllowance(address token, address spender, uint64 value) internal {
        uint64 oldAllowance = IERC20(token).allowance(tx.accounts.dataAccount.key, spender);
        forceApprove(token, spender, oldAllowance + value);
    }

    function safeDecreaseAllowance(address token, address spender, uint64 requestedDecrease) internal {
        uint64 currentAllowance = IERC20(token).allowance(tx.accounts.dataAccount.key, spender);
        require(currentAllowance >= requestedDecrease);
        forceApprove(token, spender, currentAllowance - requestedDecrease);
    }

    function forceApprove(address token, address spender, uint64 value) internal {
        if (!IERC20(token).approve(spender, value)) {
            bool ok1 = IERC20(token).approve(spender, 0);
            require(ok1);
            bool ok2 = IERC20(token).approve(spender, value);
            require(ok2);
        }
    }
}