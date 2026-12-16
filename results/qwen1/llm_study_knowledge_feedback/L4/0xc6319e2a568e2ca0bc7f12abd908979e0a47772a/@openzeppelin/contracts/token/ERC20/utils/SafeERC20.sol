interface IERC20 {
    function transfer(address to, uint64 value) external returns (bool);
    function transferFrom(address from, address to, uint64 value) external returns (bool);
    function approve(address spender, uint64 value) external returns (bool);
    function allowance(address owner, address spender) external view returns (uint64);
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

    function safeIncreaseAllowance(IERC20 token, address spender, uint64 value) internal {
        uint64 oldAllowance = token.allowance(tx.accounts.dataAccount.key, spender);
        forceApprove(token, spender, oldAllowance + value);
    }

    function safeDecreaseAllowance(IERC20 token, address spender, uint64 requestedDecrease) internal {
        uint64 currentAllowance = token.allowance(tx.accounts.dataAccount.key, spender);
        require(currentAllowance >= requestedDecrease);
        forceApprove(token, spender, currentAllowance - requestedDecrease);
    }

    function forceApprove(IERC20 token, address spender, uint64 value) internal {
        if (!token.approve(spender, value)) {
            bool s1 = token.approve(spender, 0);
            require(s1);
            bool s2 = token.approve(spender, value);
            require(s2);
        }
    }
}