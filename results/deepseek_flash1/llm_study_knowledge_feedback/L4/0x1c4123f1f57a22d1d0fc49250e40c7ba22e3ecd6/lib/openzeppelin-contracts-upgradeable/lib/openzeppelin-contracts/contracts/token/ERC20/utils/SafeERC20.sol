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
     * @dev Transfer `value` amount of `token` from the calling contract to `to`. If `token` returns no value,
     * non-reverting calls are assumed to be successful.
     */
    function safeTransfer(address token, address to, uint256 value) internal {
        if (!_safeTransfer(token, to, value, true)) {
            revert("SafeERC20FailedOperation");
        }
    }

    /**
     * @dev Transfer `value` amount of `token` from `from` to `to`, spending the approval given by `from` to the
     * calling contract. If `token` returns no value, non-reverting calls are assumed to be successful.
     */
    function safeTransferFrom(address token, address from, address to, uint256 value) internal {
        if (!_safeTransferFrom(token, from, to, value, true)) {
            revert("SafeERC20FailedOperation");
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
                revert("SafeERC20FailedDecreaseAllowance");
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
            if (!_safeApprove(token, spender, 0, true)) revert("SafeERC20FailedOperation");
            if (!_safeApprove(token, spender, value, true)) revert("SafeERC20FailedOperation");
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
        safeTransfer(token, to, value);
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
        safeTransferFrom(token, from, to, value);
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
        forceApprove(token, to, value);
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
        // Attempt the transfer via the token interface
        success = _transfer(token, to, value);
        
        if (!success && bubble) {
            revert("SafeERC20FailedOperation");
        }
        
        return success;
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
        // Attempt the transferFrom via the token interface
        success = _transferFrom(token, from, to, value);
        
        if (!success && bubble) {
            revert("SafeERC20FailedOperation");
        }
        
        return success;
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
        // Attempt the approve via the token interface
        success = _approve(token, spender, value);
        
        if (!success && bubble) {
            revert("SafeERC20FailedOperation");
        }
        
        return success;
    }

    /**
     * @dev Performs an {ERC1363} transferAndCall call.
     */
    function _transferAndCall(address token, address to, uint256 value, bytes memory data) private returns (bool) {
        // This would require the ERC1363 interface which is not available on Solana
        // Fallback to simple transfer
        return _safeTransfer(token, to, value, false);
    }

    /**
     * @dev Performs an {ERC1363} transferFromAndCall call.
     */
    function _transferFromAndCall(address token, address from, address to, uint256 value, bytes memory data) private returns (bool) {
        // This would require the ERC1363 interface which is not available on Solana
        // Fallback to simple transferFrom
        return _safeTransferFrom(token, from, to, value, false);
    }

    /**
     * @dev Performs an {ERC1363} approveAndCall call.
     */
    function _approveAndCall(address token, address to, uint256 value, bytes memory data) private returns (bool) {
        // This would require the ERC1363 interface which is not available on Solana
        // Fallback to simple approve
        return _safeApprove(token, to, value, false);
    }

    /**
     * @dev Helper function to call transfer on a token contract.
     * On Solana, this would need to be implemented using SPL Token program calls.
     * This is a placeholder that returns false since direct ERC-20 calls are not supported.
     */
    function _transfer(address token, address to, uint256 value) private returns (bool) {
        // On Solana, ERC-20 token transfers are not directly supported.
        // This would need to be implemented using SPL Token program calls.
        // For now, return false to indicate failure.
        return false;
    }

    /**
     * @dev Helper function to call transferFrom on a token contract.
     * On Solana, this would need to be implemented using SPL Token program calls.
     * This is a placeholder that returns false since direct ERC-20 calls are not supported.
     */
    function _transferFrom(address token, address from, address to, uint256 value) private returns (bool) {
        // On Solana, ERC-20 token transfers are not directly supported.
        // This would need to be implemented using SPL Token program calls.
        // For now, return false to indicate failure.
        return false;
    }

    /**
     * @dev Helper function to call approve on a token contract.
     * On Solana, this would need to be implemented using SPL Token program calls.
     * This is a placeholder that returns false since direct ERC-20 calls are not supported.
     */
    function _approve(address token, address spender, uint256 value) private returns (bool) {
        // On Solana, ERC-20 token approvals are not directly supported.
        // This would need to be implemented using SPL Token program calls.
        // For now, return false to indicate failure.
        return false;
    }

    /**
     * @dev Helper function to call allowance on a token contract.
     * On Solana, this would need to be implemented using SPL Token program calls.
     * This is a placeholder that returns 0 since direct ERC-20 calls are not supported.
     */
    function _allowance(address token, address spender) private returns (uint256) {
        // On Solana, ERC-20 token allowances are not directly supported.
        // This would need to be implemented using SPL Token program calls.
        // For now, return 0 to indicate no allowance.
        return 0;
    }
}