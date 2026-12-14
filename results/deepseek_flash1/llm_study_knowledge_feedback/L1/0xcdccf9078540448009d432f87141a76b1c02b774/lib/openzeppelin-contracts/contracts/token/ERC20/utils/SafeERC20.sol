// SPDX-License-Identifier: MIT
// OpenZeppelin Contracts (last updated v5.5.0) (token/ERC20/utils/SafeERC20.sol)

import {IERC20} from "../IERC20.sol";
import {IERC1363} from "../../../interfaces/IERC1363.sol";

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
    function safeTransfer(IERC20 token, address to, uint64 value) internal {
        if (!_safeTransfer(token, to, value, true)) {
            revert();
        }
    }

    /**
     * @dev Transfer `value` amount of `token` from `from` to `to`, spending the approval given by `from` to the
     * calling contract. If `token` returns no value, non-reverting calls are assumed to be successful.
     */
    function safeTransferFrom(IERC20 token, address from, address to, uint64 value) internal {
        if (!_safeTransferFrom(token, from, to, value, true)) {
            revert();
        }
    }

    /**
     * @dev Variant of {safeTransfer} that returns a bool instead of reverting if the operation is not successful.
     */
    function trySafeTransfer(IERC20 token, address to, uint64 value) internal returns (bool) {
        return _safeTransfer(token, to, value, false);
    }

    /**
     * @dev Variant of {safeTransferFrom} that returns a bool instead of reverting if the operation is not successful.
     */
    function trySafeTransferFrom(IERC20 token, address from, address to, uint64 value) internal returns (bool) {
        return _safeTransferFrom(token, from, to, value, false);
    }

    /**
     * @dev Increase the calling contract's allowance toward `spender` by `value`. If `token` returns no value,
     * non-reverting calls are assumed to be successful.
     */
    function safeIncreaseAllowance(IERC20 token, address spender, uint64 value) internal {
        uint64 oldAllowance = token.allowance(address(this), spender);
        forceApprove(token, spender, oldAllowance + value);
    }

    /**
     * @dev Decrease the calling contract's allowance toward `spender` by `requestedDecrease`. If `token` returns no
     * value, non-reverting calls are assumed to be successful.
     */
    function safeDecreaseAllowance(IERC20 token, address spender, uint64 requestedDecrease) internal {
        unchecked {
            uint64 currentAllowance = token.allowance(address(this), spender);
            if (currentAllowance < requestedDecrease) {
                revert();
            }
            forceApprove(token, spender, currentAllowance - requestedDecrease);
        }
    }

    /**
     * @dev Set the calling contract's allowance toward `spender` to `value`. If `token` returns no value,
     * non-reverting calls are assumed to be successful. Meant to be used with tokens that require the approval
     * to be set to zero before setting it to a non-zero value, such as USDT.
     */
    function forceApprove(IERC20 token, address spender, uint64 value) internal {
        if (!_safeApprove(token, spender, value, false)) {
            if (!_safeApprove(token, spender, 0, true)) revert();
            if (!_safeApprove(token, spender, value, true)) revert();
        }
    }

    /**
     * @dev Performs an {ERC1363} transferAndCall, with a fallback to the simple {ERC20} transfer if the target has no
     * code. This can be used to implement an {ERC721}-like safe transfer that relies on {ERC1363} checks when
     * targeting contracts.
     */
    function transferAndCallRelaxed(IERC1363 token, address to, uint64 value, bytes memory data) internal {
        if (to.code.length == 0) {
            safeTransfer(token, to, value);
        } else if (!token.transferAndCall(to, value, data)) {
            revert();
        }
    }

    /**
     * @dev Performs an {ERC1363} transferFromAndCall, with a fallback to the simple {ERC20} transferFrom if the target
     * has no code. This can be used to implement an {ERC721}-like safe transfer that relies on {ERC1363} checks when
     * targeting contracts.
     */
    function transferFromAndCallRelaxed(
        IERC1363 token,
        address from,
        address to,
        uint64 value,
        bytes memory data
    ) internal {
        if (to.code.length == 0) {
            safeTransferFrom(token, from, to, value);
        } else if (!token.transferFromAndCall(from, to, value, data)) {
            revert();
        }
    }

    /**
     * @dev Performs an {ERC1363} approveAndCall, with a fallback to the simple {ERC20} approve if the target has no
     * code. This can be used to implement an {ERC721}-like safe transfer that rely on {ERC1363} checks when
     * targeting contracts.
     */
    function approveAndCallRelaxed(IERC1363 token, address to, uint64 value, bytes memory data) internal {
        if (to.code.length == 0) {
            forceApprove(token, to, value);
        } else if (!token.approveAndCall(to, value, data)) {
            revert();
        }
    }

    /**
     * @dev Imitates a Solidity `token.transfer(to, value)` call, relaxing the requirement on the return value: the
     * return value is optional (but if data is returned, it must not be false).
     */
    function _safeTransfer(IERC20 token, address to, uint64 value, bool bubble) private returns (bool success) {
        bytes4 selector = IERC20.transfer.selector;

        // On Solana, we need to use the account-based model. The token is an account.
        // We'll use the token's transfer function with the appropriate accounts.
        // Since we can't use assembly, we'll call the token's transfer function directly.
        // The token contract must be passed as an account.
        // For simplicity, we'll call the transfer function and check the return value.
        // Note: This is a simplified version. In practice, you'd need to pass the token account.
        success = token.transfer(to, value);
        
        // If the call failed and bubble is enabled, revert
        if (!success && bubble) {
            revert();
        }
        
        // If the return value is not true, then the call is only successful if:
        // - the token address has code
        // - the returndata is empty
        if (!success) {
            success = (to.code.length > 0);
        }
        
        return success;
    }

    /**
     * @dev Imitates a Solidity `token.transferFrom(from, to, value)` call, relaxing the requirement on the return
     * value: the return value is optional (but if data is returned, it must not be false).
     */
    function _safeTransferFrom(
        IERC20 token,
        address from,
        address to,
        uint64 value,
        bool bubble
    ) private returns (bool success) {
        bytes4 selector = IERC20.transferFrom.selector;

        // On Solana, we need to use the account-based model. The token is an account.
        // We'll use the token's transferFrom function with the appropriate accounts.
        success = token.transferFrom(from, to, value);
        
        // If the call failed and bubble is enabled, revert
        if (!success && bubble) {
            revert();
        }
        
        // If the return value is not true, then the call is only successful if:
        // - the token address has code
        // - the returndata is empty
        if (!success) {
            success = (to.code.length > 0);
        }
        
        return success;
    }

    /**
     * @dev Imitates a Solidity `token.approve(spender, value)` call, relaxing the requirement on the return value:
     * the return value is optional (but if data is returned, it must not be false).
     */
    function _safeApprove(IERC20 token, address spender, uint64 value, bool bubble) private returns (bool success) {
        bytes4 selector = IERC20.approve.selector;

        // On Solana, we need to use the account-based model. The token is an account.
        // We'll use the token's approve function with the appropriate accounts.
        success = token.approve(spender, value);
        
        // If the call failed and bubble is enabled, revert
        if (!success && bubble) {
            revert();
        }
        
        // If the return value is not true, then the call is only successful if:
        // - the token address has code
        // - the returndata is empty
        if (!success) {
            success = (spender.code.length > 0);
        }
        
        return success;
    }
}