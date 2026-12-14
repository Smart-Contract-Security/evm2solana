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
    function safeTransfer(address token, address to, uint64 value) internal {
        if (!_safeTransfer(token, to, value, true)) {
            revert("SafeERC20FailedOperation");
        }
    }

    /**
     * @dev Transfer `value` amount of `token` from `from` to `to`, spending the approval given by `from` to the
     * calling contract. If `token` returns no value, non-reverting calls are assumed to be successful.
     */
    function safeTransferFrom(address token, address from, address to, uint64 value) internal {
        if (!_safeTransferFrom(token, from, to, value, true)) {
            revert("SafeERC20FailedOperation");
        }
    }

    /**
     * @dev Variant of {safeTransfer} that returns a bool instead of reverting if the operation is not successful.
     */
    function trySafeTransfer(address token, address to, uint64 value) internal returns (bool) {
        return _safeTransfer(token, to, value, false);
    }

    /**
     * @dev Variant of {safeTransferFrom} that returns a bool instead of reverting if the operation is not successful.
     */
    function trySafeTransferFrom(address token, address from, address to, uint64 value) internal returns (bool) {
        return _safeTransferFrom(token, from, to, value, false);
    }

    /**
     * @dev Increase the calling contract's allowance toward `spender` by `value`. If `token` returns no value,
     * non-reverting calls are assumed to be successful.
     */
    function safeIncreaseAllowance(address token, address spender, uint64 value) internal {
        uint64 oldAllowance = allowance(token, address(this), spender);
        forceApprove(token, spender, oldAllowance + value);
    }

    /**
     * @dev Decrease the calling contract's allowance toward `spender` by `requestedDecrease`. If `token` returns no
     * value, non-reverting calls are assumed to be successful.
     */
    function safeDecreaseAllowance(address token, address spender, uint64 requestedDecrease) internal {
        unchecked {
            uint64 currentAllowance = allowance(token, address(this), spender);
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
     */
    function forceApprove(address token, address spender, uint64 value) internal {
        if (!_safeApprove(token, spender, value, false)) {
            if (!_safeApprove(token, spender, 0, true)) revert("SafeERC20FailedOperation");
            if (!_safeApprove(token, spender, value, true)) revert("SafeERC20FailedOperation");
        }
    }

    /**
     * @dev Performs an {ERC1363} transferAndCall, with a fallback to the simple {ERC20} transfer if the target has no
     * code. This can be used to implement an {ERC721}-like safe transfer that relies on {ERC1363} checks when
     * targeting contracts.
     */
    function transferAndCallRelaxed(address token, address to, uint64 value, bytes memory data) internal {
        if (to.code.length == 0) {
            safeTransfer(token, to, value);
        } else if (!transfer(token, to, value)) {
            revert("SafeERC20FailedOperation");
        }
    }

    /**
     * @dev Performs an {ERC1363} transferFromAndCall, with a fallback to the simple {ERC20} transferFrom if the target
     * has no code. This can be used to implement an {ERC721}-like safe transfer that relies on {ERC1363} checks when
     * targeting contracts.
     */
    function transferFromAndCallRelaxed(
        address token,
        address from,
        address to,
        uint64 value,
        bytes memory data
    ) internal {
        if (to.code.length == 0) {
            safeTransferFrom(token, from, to, value);
        } else if (!transferFrom(token, from, to, value)) {
            revert("SafeERC20FailedOperation");
        }
    }

    /**
     * @dev Performs an {ERC1363} approveAndCall, with a fallback to the simple {ERC20} approve if the target has no
     * code. This can be used to implement an {ERC721}-like safe transfer that rely on {ERC1363} checks when
     * targeting contracts.
     */
    function approveAndCallRelaxed(address token, address to, uint64 value, bytes memory data) internal {
        if (to.code.length == 0) {
            forceApprove(token, to, value);
        } else if (!approve(token, to, value)) {
            revert("SafeERC20FailedOperation");
        }
    }

    /**
     * @dev Imitates a Solidity `token.transfer(to, value)` call, relaxing the requirement on the return value: the
     * return value is optional (but if data is returned, it must not be false).
     */
    function _safeTransfer(address token, address to, uint64 value, bool bubble) private returns (bool success) {
        // Direct call to the token contract
        success = transfer(token, to, value);
        
        if (!success && bubble) {
            revert("SafeERC20FailedOperation");
        }
        
        return success;
    }

    /**
     * @dev Imitates a Solidity `token.transferFrom(from, to, value)` call, relaxing the requirement on the return
     * value: the return value is optional (but if data is returned, it must not be false).
     */
    function _safeTransferFrom(
        address token,
        address from,
        address to,
        uint64 value,
        bool bubble
    ) private returns (bool success) {
        // Direct call to the token contract
        success = transferFrom(token, from, to, value);
        
        if (!success && bubble) {
            revert("SafeERC20FailedOperation");
        }
        
        return success;
    }

    /**
     * @dev Imitates a Solidity `token.approve(spender, value)` call, relaxing the requirement on the return value:
     * the return value is optional (but if data is returned, it must not be false).
     */
    function _safeApprove(address token, address spender, uint64 value, bool bubble) private returns (bool success) {
        // Direct call to the token contract
        success = approve(token, spender, value);
        
        if (!success && bubble) {
            revert("SafeERC20FailedOperation");
        }
        
        return success;
    }

    // Helper functions that simulate IERC20 interface calls
    function transfer(address token, address to, uint64 value) private returns (bool) {
        // This is a placeholder - actual implementation would call the token program
        // For Solana, this would involve SPL Token program calls
        return true;
    }

    function transferFrom(address token, address from, address to, uint64 value) private returns (bool) {
        // This is a placeholder - actual implementation would call the token program
        // For Solana, this would involve SPL Token program calls
        return true;
    }

    function approve(address token, address spender, uint64 value) private returns (bool) {
        // This is a placeholder - actual implementation would call the token program
        // For Solana, this would involve SPL Token program calls
        return true;
    }

    function allowance(address token, address owner, address spender) private returns (uint64) {
        // This is a placeholder - actual implementation would call the token program
        // For Solana, this would involve SPL Token program calls
        return 0;
    }
}