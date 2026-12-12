// SPDX-License-Identifier: MIT

import "solana";

interface IERC20 {
    function transfer(address to, uint64 value) external returns (bool);
    function transferFrom(address from, address to, uint64 value) external returns (bool);
    function approve(address spender, uint64 value) external returns (bool);
    function allowance(address owner, address spender) external view returns (uint64);
}

library SafeERC20 {

    @account(tokenAccount)
    @mutableSigner(payer)
    function safeTransfer(IERC20 token, address tokenAccount, address to, uint64 value, address payer) internal {
        token.transfer(to, value);
    }

    @account(tokenAccount)
    @mutableSigner(payer)
    function safeTransferFrom(IERC20 token, address tokenAccount, address from, address to, uint64 value, address payer) internal {
        token.transferFrom(from, to, value);
    }

    @account(tokenAccount)
    @mutableSigner(payer)
    function safeApprove(IERC20 token, address tokenAccount, address spender, uint64 value, address payer) internal {
        require(
            (value == 0) || (token.allowance(tx.accounts.dataAccount.key, spender) == 0),
            "SafeERC20: approve from non-zero to non-zero allowance"
        );
        token.approve(spender, value);
    }

    @account(tokenAccount)
    @mutableSigner(payer)
    function safeIncreaseAllowance(IERC20 token, address tokenAccount, address spender, uint64 value, address payer) internal {
        uint64 oldAllowance = token.allowance(tx.accounts.dataAccount.key, spender);
        token.approve(spender, oldAllowance + value);
    }

    @account(tokenAccount)
    @mutableSigner(payer)
    function safeDecreaseAllowance(IERC20 token, address tokenAccount, address spender, uint64 value, address payer) internal {
        uint64 oldAllowance = token.allowance(tx.accounts.dataAccount.key, spender);
        require(oldAllowance >= value, "SafeERC20: decreased allowance below zero");
        token.approve(spender, oldAllowance - value);
    }

    @account(tokenAccount)
    @mutableSigner(payer)
    function forceApprove(IERC20 token, address tokenAccount, address spender, uint64 value, address payer) internal {
        try token.approve(spender, value) returns (bool success) {
            if (!success) {
                token.approve(spender, 0);
                token.approve(spender, value);
            }
        } catch {
            token.approve(spender, 0);
            token.approve(spender, value);
        }
    }
}