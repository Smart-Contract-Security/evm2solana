// SPDX-License-Identifier: MIT
// OpenZeppelin Contracts (last updated v5.2.0) (utils/Address.sol)

pragma solidity ^0.8.20;

/**
 * @dev Collection of functions related to the address type
 */
library Address {
    /**
     * @dev Replacement for Solidity's `transfer`: sends `amount` wei to
     * `recipient`, forwarding all available gas and reverting on errors.
     */
    function sendValue(address payable recipient, uint256 amount) internal {
        if (tx.accounts.this_account.lamports < amount) {
            revert("InsufficientBalance");
        }

        AccountMeta[] memory metas = new AccountMeta[](tx.accounts.length);
        for (uint i = 0; i < tx.accounts.length; i++) {
            metas[i] = AccountMeta({
                pubkey: tx.accounts[i].pubkey,
                is_writable: tx.accounts[i].is_writable,
                is_signer: tx.accounts[i].is_signer
            });
        }

        (bool success, bytes memory returndata) = recipient.call{value: amount, accounts: metas}("");
        if (!success) {
            _revert(returndata);
        }
    }

    /**
     * @dev Performs a Solidity function call using a low level `call`.
     */
    function functionCall(address target, bytes memory data) internal returns (bytes memory) {
        return functionCallWithValue(target, data, 0);
    }

    /**
     * @dev Same as {xref-Address-functionCall-address-bytes-}[`functionCall`],
     * but also transferring `value` wei to `target`.
     */
    function functionCallWithValue(address target, bytes memory data, uint256 value) internal returns (bytes memory) {
        if (tx.accounts.this_account.lamports < value) {
            revert("InsufficientBalance");
        }

        AccountMeta[] memory metas = new AccountMeta[](tx.accounts.length);
        for (uint i = 0; i < tx.accounts.length; i++) {
            metas[i] = AccountMeta({
                pubkey: tx.accounts[i].pubkey,
                is_writable: tx.accounts[i].is_writable,
                is_signer: tx.accounts[i].is_signer
            });
        }

        (bool success, bytes memory returndata) = target.call{value: value, accounts: metas}(data);
        return verifyCallResultFromTarget(target, success, returndata);
    }

    /**
     * @dev Same as {xref-Address-functionCall-address-bytes-}[`functionCall`],
     * but performing a static call.
     * Note: staticcall is not supported on Solana, falls back to regular call.
     */
    function functionStaticCall(address target, bytes memory data) internal view returns (bytes memory) {
        AccountMeta[] memory metas = new AccountMeta[](tx.accounts.length);
        for (uint i = 0; i < tx.accounts.length; i++) {
            metas[i] = AccountMeta({
                pubkey: tx.accounts[i].pubkey,
                is_writable: tx.accounts[i].is_writable,
                is_signer: tx.accounts[i].is_signer
            });
        }

        (bool success, bytes memory returndata) = target.call{accounts: metas}(data);
        return verifyCallResultFromTarget(target, success, returndata);
    }

    /**
     * @dev Same as {xref-Address-functionCall-address-bytes-}[`functionCall`],
     * but performing a delegate call.
     * Note: delegatecall is not supported on Solana, falls back to regular call.
     */
    function functionDelegateCall(address target, bytes memory data) internal returns (bytes memory) {
        AccountMeta[] memory metas = new AccountMeta[](tx.accounts.length);
        for (uint i = 0; i < tx.accounts.length; i++) {
            metas[i] = AccountMeta({
                pubkey: tx.accounts[i].pubkey,
                is_writable: tx.accounts[i].is_writable,
                is_signer: tx.accounts[i].is_signer
            });
        }

        (bool success, bytes memory returndata) = target.call{accounts: metas}(data);
        return verifyCallResultFromTarget(target, success, returndata);
    }

    /**
     * @dev Tool to verify that a low level call to smart-contract was successful, and reverts if the target
     * was not a contract or bubbling up the revert reason (falling back to {FailedCall}) in case
     * of an unsuccessful call.
     */
    function verifyCallResultFromTarget(
        address target,
        bool success,
        bytes memory returndata
    ) internal view returns (bytes memory) {
        if (!success) {
            _revert(returndata);
        } else {
            // On Solana, address.code is not supported, so we skip the empty code check
            return returndata;
        }
    }

    /**
     * @dev Tool to verify that a low level call was successful, and reverts if it wasn't, either by bubbling the
     * revert reason or with a default {FailedCall} error.
     */
    function verifyCallResult(bool success, bytes memory returndata) internal pure returns (bytes memory) {
        if (!success) {
            _revert(returndata);
        } else {
            return returndata;
        }
    }

    /**
     * @dev Reverts with returndata if present. Otherwise reverts with FailedCall.
     */
    function _revert(bytes memory returndata) private pure {
        // Look for revert reason and bubble it up if present
        if (returndata.length > 0) {
            // On Solana, mload is not available, so we revert with a generic message
            revert("call reverted");
        } else {
            revert("FailedCall");
        }
    }
}