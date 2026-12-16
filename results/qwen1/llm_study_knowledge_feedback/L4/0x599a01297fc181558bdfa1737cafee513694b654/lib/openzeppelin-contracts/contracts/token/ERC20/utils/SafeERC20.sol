// SPDX-License-Identifier: MIT
import 'solana';

@program_id("Token11111111111111111111111111111111111111")
contract IERC20 {
    function transfer(address to, uint64 value) external virtual returns (bool) {}
    function transferFrom(address from, address to, uint64 value) external virtual returns (bool) {}
    function approve(address spender, uint64 value) external virtual returns (bool) {}
    function allowance(address owner, address spender) external view virtual returns (uint64) {}
}

library SafeERC20 {
    function safeTransfer(address tokenProgram, address to, uint64 value, AccountInfo tokenAccount, AccountInfo toAccount) internal {
        IERC20(tokenProgram).transfer{accounts: [tokenAccount, toAccount]}(to, value);
    }

    function safeTransferFrom(address tokenProgram, address from, address to, uint64 value, AccountInfo tokenAccount, AccountInfo fromAccount, AccountInfo toAccount) internal {
        IERC20(tokenProgram).transferFrom{accounts: [tokenAccount, fromAccount, toAccount]}(from, to, value);
    }

    function safeApprove(address tokenProgram, address spender, uint64 value, AccountInfo tokenAccount, AccountInfo spenderAccount, AccountInfo dataAccount) internal {
        require(
            (value == 0) || (IERC20(tokenProgram).allowance{accounts: [tokenAccount, dataAccount, spenderAccount]}(dataAccount.key, spender) == 0),
            "SafeERC20: approve from non-zero to non-zero allowance"
        );
        IERC20(tokenProgram).approve{accounts: [tokenAccount, spenderAccount]}(spender, value);
    }

    function safeIncreaseAllowance(address tokenProgram, address spender, uint64 value, AccountInfo tokenAccount, AccountInfo spenderAccount, AccountInfo dataAccount) internal {
        uint64 oldAllowance = IERC20(tokenProgram).allowance{accounts: [tokenAccount, dataAccount, spenderAccount]}(dataAccount.key, spender);
        IERC20(tokenProgram).approve{accounts: [tokenAccount, spenderAccount]}(spender, oldAllowance + value);
    }

    function safeDecreaseAllowance(address tokenProgram, address spender, uint64 value, AccountInfo tokenAccount, AccountInfo spenderAccount, AccountInfo dataAccount) internal {
        uint64 oldAllowance = IERC20(tokenProgram).allowance{accounts: [tokenAccount, dataAccount, spenderAccount]}(dataAccount.key, spender);
        require(oldAllowance >= value, "SafeERC20: decreased allowance below zero");
        IERC20(tokenProgram).approve{accounts: [tokenAccount, spenderAccount]}(spender, oldAllowance - value);
    }

    function forceApprove(address tokenProgram, address spender, uint64 value, AccountInfo tokenAccount, AccountInfo spenderAccount) internal {
        IERC20(tokenProgram).approve{accounts: [tokenAccount, spenderAccount]}(spender, value);
    }
}