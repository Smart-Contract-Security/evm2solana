// SPDX-License-Identifier: MIT
// OpenZeppelin Contracts (last updated v5.1.0) (utils/Address.sol)

pragma solidity ^0.8.20;

/**
 * @dev Collection of functions related to the address type
 */
@program_id("Address111111111111111111111111111111111111")
contract Address {
    /**
     * @dev Replacement for Solidity's `transfer`: sends `amount` lamports to
     * `recipient`, forwarding all available gas and reverting on errors.
     */
    function sendValue(address recipient, uint256 amount) external {
        if (tx.accounts.this.lamports < amount) {
            revert("InsufficientBalance");
        }

        (bool success, ) = recipient.call{accounts: tx.accounts, value: amount}("");
        if (!success) {
            revert("FailedInnerCall");
        }
    }

    /**
     * @dev Performs a Solidity function call using a low level `call`. A
     * plain `call` is an unsafe replacement for a function call: use this
     * function instead.
     */
    function functionCall(address target, bytes memory data) external returns (bytes memory) {
        return functionCallWithValue(target, data, 0);
    }

    /**
     * @dev Same as {xref-Address-functionCall-address-bytes-}[`functionCall`],
     * but also transferring `value` lamports to `target`.
     */
    function functionCallWithValue(address target, bytes memory data, uint256 value) public returns (bytes memory) {
        if (tx.accounts.this.lamports < value) {
            revert("InsufficientBalance");
        }
        (bool success, bytes memory returndata) = target.call{accounts: tx.accounts, value: value}(data);
        return verifyCallResultFromTarget(target, success, returndata);
    }

    /**
     * @dev Same as {xref-Address-functionCall-address-bytes-}[`functionCall`],
     * but performing a static call.
     * Note: staticcall is not supported on Solana; falls back to a regular call.
     */
    function functionStaticCall(address target, bytes memory data) external view returns (bytes memory) {
        (bool success, bytes memory returndata) = target.call{accounts: tx.accounts}(data);
        return verifyCallResultFromTarget(target, success, returndata);
    }

    /**
     * @dev Same as {xref-Address-functionCall-address-bytes-}[`functionCall`],
     * but performing a delegate call.
     * Note: delegatecall is not supported on Solana; falls back to a regular call.
     */
    function functionDelegateCall(address target, bytes memory data) external returns (bytes memory) {
        (bool success, bytes memory returndata) = target.call{accounts: tx.accounts}(data);
        return verifyCallResultFromTarget(target, success, returndata);
    }

    /**
     * @dev Tool to verify that a low level call to smart-contract was successful, and reverts if the target
     * was not a contract or bubbling up the revert reason (falling back to {FailedInnerCall}) in case
     * of an unsuccessful call.
     */
    function verifyCallResultFromTarget(
        address target,
        bool success,
        bytes memory returndata
    ) public view returns (bytes memory) {
        if (!success) {
            _revert(returndata);
        } else {
            // On Solana, address.code is not supported, so we skip the empty code check
            return returndata;
        }
    }

    /**
     * @dev Tool to verify that a low level call was successful, and reverts if it wasn't, either by bubbling the
     * revert reason or with a default {FailedInnerCall} error.
     */
    function verifyCallResult(bool success, bytes memory returndata) external pure returns (bytes memory) {
        if (!success) {
            _revert(returndata);
        } else {
            return returndata;
        }
    }

    /**
     * @dev Reverts with returndata if present. Otherwise reverts with {FailedInnerCall}.
     */
    function _revert(bytes memory returndata) private pure {
        // Look for revert reason and bubble it up if present
        if (returndata.length > 0) {
            // mload is not available on Solana; revert with a generic message instead
            revert("low-level call reverted");
        } else {
            revert("FailedInnerCall");
        }
    }
}