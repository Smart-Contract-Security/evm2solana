interface IERC20 {
    function transfer(address to, uint64 value) external returns (bool);
    function transferFrom(address from, address to, uint64 value) external returns (bool);
    function approve(address spender, uint64 value) external returns (bool);
    function allowance(address owner, address spender) external view returns (uint64);
}

contract SafeERC20 {
    function safeTransfer(IERC20 token, address to, uint64 value) internal {
        token.transfer(to, value);
    }

    function safeTransferFrom(IERC20 token, address from, address to, uint64 value) internal {
        token.transferFrom(from, to, value);
    }

    function trySafeTransfer(IERC20 token, address to, uint64 value) internal returns (bool) {
        return token.transfer(to, value);
    }

    function trySafeTransferFrom(IERC20 token, address from, address to, uint64 value) internal returns (bool) {
        return token.transferFrom(from, to, value);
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
            token.approve(spender, 0);
            token.approve(spender, value);
        }
    }
}