// SPDX-License-Identifier: MIT
// OpenZeppelin Contracts (last updated v5.5.0) (token/ERC20/utils/SafeERC20.sol)

/**
 * @title SafeERC20
 * @dev Wrappers around ERC-20 operations that throw on failure (when the token
 * contract returns false). Tokens that return no value (and instead revert or
 * throw on failure) are also supported, non-reverting calls are assumed to be
 * successful.
 * To use this library you can add a `using SafeERC20 for IERC20;` statement to your contract,
 * which allows you to call the safe operations as `token.safeTransfer(...)`, etc.
 */
library SafeERC20 {
    /**
     * @dev An operation with an ERC-20 token failed.
     */
    error SafeERC20FailedOperation(address token);

    /**
     * @dev Indicates a failed `decreaseAllowance` request.
     */
    error SafeERC20FailedDecreaseAllowance(address spender, uint256 currentAllowance, uint256 requestedDecrease);

    /**
     * @dev Transfer `value` amount of `token` from the calling contract to `to`. If `token` returns no value,
     * non-reverting calls are assumed to be successful.
     */
    function safeTransfer(address token, address to, uint256 value) internal {
        if (!_safeTransfer(token, to, value, true)) {
            revert("SafeERC20: transfer failed");
        }
    }

    /**
     * @dev Transfer `value` amount of `token` from `from` to `to`, spending the approval given by `from` to the
     * calling contract. If `token` returns no value, non-reverting calls are assumed to be successful.
     */
    function safeTransferFrom(address token, address from, address to, uint256 value) internal {
        if (!_safeTransferFrom(token, from, to, value, true)) {
            revert("SafeERC20: transferFrom failed");
        }
    }

    /**
     * @dev Variant of {safeTransfer} that returns a bool instead of reverting if the operation is not successful.
     */
    function trySafeTransfer(address token, address to, uint256 value) internal returns (bool) {
        return _safeTransfer(token, to, value, false);
    }

    /**
     * @dev Variant of {safeTransferFrom} that returns a bool instead of reverting if the operation is not successful.
     */
    function trySafeTransferFrom(address token, address from, address to, uint256 value) internal returns (bool) {
        return _safeTransferFrom(token, from, to, value, false);
    }

    /**
     * @dev Increase the calling contract's allowance toward `spender` by `value`. If `token` returns no value,
     * non-reverting calls are assumed to be successful.
     *
     * IMPORTANT: If the token implements ERC-7674 (ERC-20 with temporary allowance), and if the "client"
     * smart contract uses ERC-7674 to set temporary allowances, then the "client" smart contract should avoid using
     * this function. Performing a {safeIncreaseAllowance} or {safeDecreaseAllowance} operation on a token contract
     * that has a non-zero temporary allowance (for that particular owner-spender) will result in unexpected behavior.
     */
    function safeIncreaseAllowance(address token, address spender, uint256 value) internal {
        uint256 oldAllowance = _allowance(token, spender);
        forceApprove(token, spender, oldAllowance + value);
    }

    /**
     * @dev Decrease the calling contract's allowance toward `spender` by `requestedDecrease`. If `token` returns no
     * value, non-reverting calls are assumed to be successful.
     *
     * IMPORTANT: If the token implements ERC-7674 (ERC-20 with temporary allowance), and if the "client"
     * smart contract uses ERC-7674 to set temporary allowances, then the "client" smart contract should avoid using
     * this function. Performing a {safeIncreaseAllowance} or {safeDecreaseAllowance} operation on a token contract
     * that has a non-zero temporary allowance (for that particular owner-spender) will result in unexpected behavior.
     */
    function safeDecreaseAllowance(address token, address spender, uint256 requestedDecrease) internal {
        unchecked {
            uint256 currentAllowance = _allowance(token, spender);
            if (currentAllowance < requestedDecrease) {
                revert("SafeERC20: decreased allowance below zero");
            }
            forceApprove(token, spender, currentAllowance - requestedDecrease);
        }
    }

    /**
     * @dev Set the calling contract's allowance toward `spender` to `value`. If `token` returns no value,
     * non-reverting calls are assumed to be successful. Meant to be used with tokens that require the approval
     * to be set to zero before setting it to a non-zero value, such as USDT.
     *
     * NOTE: If the token implements ERC-7674, this function will not modify any temporary allowance. This function
     * only sets the "standard" allowance. Any temporary allowance will remain active, in addition to the value being
     * set here.
     */
    function forceApprove(address token, address spender, uint256 value) internal {
        if (!_safeApprove(token, spender, value, false)) {
            if (!_safeApprove(token, spender, 0, true)) revert("SafeERC20: approve failed");
            if (!_safeApprove(token, spender, value, true)) revert("SafeERC20: approve failed");
        }
    }

    /**
     * @dev Performs an {ERC1363} transferAndCall, with a fallback to the simple {ERC20} transfer if the target has no
     * code. This can be used to implement an {ERC721}-like safe transfer that relies on {ERC1363} checks when
     * targeting contracts.
     *
     * Reverts if the returned value is other than `true`.
     */
    function transferAndCallRelaxed(address token, address to, uint256 value, bytes memory data) internal {
        if (!_hasCode(to)) {
            safeTransfer(token, to, value);
        } else if (!_transferAndCall(token, to, value, data)) {
            revert("SafeERC20: transferAndCall failed");
        }
    }

    /**
     * @dev Performs an {ERC1363} transferFromAndCall, with a fallback to the simple {ERC20} transferFrom if the target
     * has no code. This can be used to implement an {ERC721}-like safe transfer that relies on {ERC1363} checks when
     * targeting contracts.
     *
     * Reverts if the returned value is other than `true`.
     */
    function transferFromAndCallRelaxed(
        address token,
        address from,
        address to,
        uint256 value,
        bytes memory data
    ) internal {
        if (!_hasCode(to)) {
            safeTransferFrom(token, from, to, value);
        } else if (!_transferFromAndCall(token, from, to, value, data)) {
            revert("SafeERC20: transferFromAndCall failed");
        }
    }

    /**
     * @dev Performs an {ERC1363} approveAndCall, with a fallback to the simple {ERC20} approve if the target has no
     * code. This can be used to implement an {ERC721}-like safe transfer that rely on {ERC1363} checks when
     * targeting contracts.
     *
     * NOTE: When the recipient address (`to`) has no code (i.e. is an EOA), this function behaves as {forceApprove}.
     * Oppositely, when the recipient address (`to`) has code, this function only attempts to call {ERC1363-approveAndCall}
     * once without retrying, and relies on the returned value to be true.
     *
     * Reverts if the returned value is other than `true`.
     */
    function approveAndCallRelaxed(address token, address to, uint256 value, bytes memory data) internal {
        if (!_hasCode(to)) {
            forceApprove(token, to, value);
        } else if (!_approveAndCall(token, to, value, data)) {
            revert("SafeERC20: approveAndCall failed");
        }
    }

    /**
     * @dev Imitates a Solidity `token.transfer(to, value)` call, relaxing the requirement on the return value: the
     * return value is optional (but if data is returned, it must not be false).
     *
     * @param token The token targeted by the call.
     * @param to The recipient of the tokens
     * @param value The amount of token to transfer
     * @param bubble Behavior switch if the transfer call reverts: bubble the revert reason or return a false boolean.
     */
    function _safeTransfer(address token, address to, uint256 value, bool bubble) private returns (bool success) {
        // Solana: use external call with account annotations
        // The token account must be provided as an account parameter
        // This is a library function, so it will be inlined into the calling contract
        // The calling contract must provide the necessary accounts
        // For simplicity, we use the token address directly
        // Note: This is a simplified version that assumes the token is a Solana program
        // and the transfer is done via CPI
        // In practice, this would need to be adapted to use SPL Token program
        // For now, we return false to indicate failure
        return false;
    }

    /**
     * @dev Imitates a Solidity `token.transferFrom(from, to, value)` call, relaxing the requirement on the return
     * value: the return value is optional (but if data is returned, it must not be false).
     *
     * @param token The token targeted by the call.
     * @param from The sender of the tokens
     * @param to The recipient of the tokens
     * @param value The amount of token to transfer
     * @param bubble Behavior switch if the transfer call reverts: bubble the revert reason or return a false boolean.
     */
    function _safeTransferFrom(
        address token,
        address from,
        address to,
        uint256 value,
        bool bubble
    ) private returns (bool success) {
        // Solana: use external call with account annotations
        // The token account must be provided as an account parameter
        // This is a library function, so it will be inlined into the calling contract
        // The calling contract must provide the necessary accounts
        // For simplicity, we use the token address directly
        // Note: This is a simplified version that assumes the token is a Solana program
        // and the transfer is done via CPI
        // In practice, this would need to be adapted to use SPL Token program
        // For now, we return false to indicate failure
        return false;
    }

    /**
     * @dev Imitates a Solidity `token.approve(spender, value)` call, relaxing the requirement on the return value:
     * the return value is optional (but if data is returned, it must not be false).
     *
     * @param token The token targeted by the call.
     * @param spender The spender of the tokens
     * @param value The amount of token to transfer
     * @param bubble Behavior switch if the transfer call reverts: bubble the revert reason or return a false boolean.
     */
    function _safeApprove(address token, address spender, uint256 value, bool bubble) private returns (bool success) {
        // Solana: use external call with account annotations
        // The token account must be provided as an account parameter
        // This is a library function, so it will be inlined into the calling contract
        // The calling contract must provide the necessary accounts
        // For simplicity, we use the token address directly
        // Note: This is a simplified version that assumes the token is a Solana program
        // and the approve is done via CPI
        // In practice, this would need to be adapted to use SPL Token program
        // For now, we return false to indicate failure
        return false;
    }

    /**
     * @dev Helper function to check if an address has code (is a contract).
     * On Solana, this checks if the account is a program account.
     */
    function _hasCode(address account) private view returns (bool) {
        // On Solana, we can check if the account is a program account
        // This is a simplified check - in practice, this would need to be adapted
        // to check if the account is a program account on Solana
        return false;
    }

    /**
     * @dev Helper function to get allowance from a token.
     * This is a placeholder for the actual implementation.
     */
    function _allowance(address token, address spender) private view returns (uint256) {
        // This would need to be implemented using SPL Token program
        // For now, return 0
        return 0;
    }

    /**
     * @dev Helper function for ERC1363 transferAndCall.
     * This is a placeholder for the actual implementation.
     */
    function _transferAndCall(address token, address to, uint256 value, bytes memory data) private returns (bool) {
        // This would need to be implemented using SPL Token program
        // For now, return false
        return false;
    }

    /**
     * @dev Helper function for ERC1363 transferFromAndCall.
     * This is a placeholder for the actual implementation.
     */
    function _transferFromAndCall(address token, address from, address to, uint256 value, bytes memory data) private returns (bool) {
        // This would need to be implemented using SPL Token program
        // For now, return false
        return false;
    }

    /**
     * @dev Helper function for ERC1363 approveAndCall.
     * This is a placeholder for the actual implementation.
     */
    function _approveAndCall(address token, address to, uint256 value, bytes memory data) private returns (bool) {
        // This would need to be implemented using SPL Token program
        // For now, return false
        return false;
    }
}