// SPDX-License-Identifier: MIT
// OpenZeppelin Contracts (last updated v5.5.0) (utils/Address.sol)

pragma solidity ^0.8.20;

/**
 * @dev Collection of functions related to the address type
 */
library Address {
    /**
     * @dev Replacement for Solidity's `transfer`: sends `amount` lamports to
     * `recipient`, forwarding all available gas and reverting on errors.
     */
    function sendValue(address payable recipient, uint256 amount) internal {
        if (tx.accounts.this_program.lamports < amount) {
            revert("InsufficientBalance");
        }
        (bool success, ) = recipient.call{accounts: tx.accounts, value: amount}("");
        if (!success) {
            revert("FailedCall");
        }
    }

    /**
     * @dev Performs a Solidity function call using a low level `call`. A
     * plain `call` is an unsafe replacement for a function call: use this
     * function instead.
     */
    function functionCall(address target, bytes memory data) internal returns (bytes memory) {
        return functionCallWithValue(target, data, 0);
    }

    /**
     * @dev Same as {xref-Address-functionCall-address-bytes-}[`functionCall`],
     * but also transferring `value` lamports to `target`.
     */
    function functionCallWithValue(address target, bytes memory data, uint256 value) internal returns (bytes memory) {
        if (tx.accounts.this_program.lamports < value) {
            revert("InsufficientBalance");
        }
        (bool success, bytes memory returndata) = target.call{accounts: tx.accounts, value: value}(data);
        if (success && returndata.length > 0) {
            return returndata;
        } else if (success) {
            revert("AddressEmptyCode");
        } else {
            revert("FailedCall");
        }
    }

    /**
     * @dev Same as {xref-Address-functionCall-address-bytes-}[`functionCall`],
     * but performing a static call. On Solana, staticcall is not supported,
     * so we fall back to a regular call.
     */
    function functionStaticCall(address target, bytes memory data) internal view returns (bytes memory) {
        (bool success, bytes memory returndata) = target.call{accounts: tx.accounts}(data);
        if (success && returndata.length > 0) {
            return returndata;
        } else if (success) {
            revert("AddressEmptyCode");
        } else {
            revert("FailedCall");
        }
    }

    /**
     * @dev Same as {xref-Address-functionCall-address-bytes-}[`functionCall`],
     * but performing a delegate call. On Solana, delegatecall is not supported,
     * so we fall back to a regular call.
     */
    function functionDelegateCall(address target, bytes memory data) internal returns (bytes memory) {
        (bool success, bytes memory returndata) = target.call{accounts: tx.accounts}(data);
        if (success && returndata.length > 0) {
            return returndata;
        } else if (success) {
            revert("AddressEmptyCode");
        } else {
            revert("FailedCall");
        }
    }

    /**
     * @dev Tool to verify that a low level call to smart-contract was successful, and reverts if the target
     * was not a contract or bubbling up the revert reason (falling back to {FailedCall}) in case
     * of an unsuccessful call.
     *
     * NOTE: This function is DEPRECATED and may be removed in the next major release.
     */
    function verifyCallResultFromTarget(
        address target,
        bool success,
        bytes memory returndata
    ) internal view returns (bytes memory) {
        if (success && returndata.length > 0) {
            return returndata;
        } else if (success) {
            revert("AddressEmptyCode");
        } else {
            revert("FailedCall");
        }
    }

    /**
     * @dev Tool to verify that a low level call was successful, and reverts if it wasn't, either by bubbling the
     * revert reason or with a default {FailedCall} error.
     */
    function verifyCallResult(bool success, bytes memory returndata) internal pure returns (bytes memory) {
        if (success) {
            return returndata;
        } else {
            revert("FailedCall");
        }
    }
}