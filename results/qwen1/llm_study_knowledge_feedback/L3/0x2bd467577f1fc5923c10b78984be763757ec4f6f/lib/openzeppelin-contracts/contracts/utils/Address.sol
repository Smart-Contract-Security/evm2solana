// SPDX-License-Identifier: MIT
// OpenZeppelin Contracts (last updated v5.1.0) (utils/Address.sol)
// Ported for Solana via Solang

/**
 * @dev Collection of functions related to the address type
 */
library Address {
    /**
     * @dev Replacement for Solidity's `transfer`: sends `amount` wei to
     * `recipient`, forwarding all available gas and reverting on errors.
     *
     * Note: On Solana, value transfer via function calls is unsupported.
     * This function has been adapted as a no-op stub.
     */
    function sendValue(address recipient, uint64 amount) internal {
        // Value transfer via function calls is unsupported on Solana.
        // Use SPL Token or system program transfers instead.
    }

    /**
     * @dev Performs a Solidity function call using a low level `call`. A
     * plain `call` is an unsafe replacement for a function call: use this
     * function instead.
     *
     * Note: On Solana, external calls require explicitly providing accounts.
     * This is a stub that returns empty data.
     */
    function functionCall(address target, bytes memory data) internal returns (bytes memory) {
        return functionCallWithValue(target, data, 0);
    }

    /**
     * @dev Same as {xref-Address-functionCall-address-bytes-}[`functionCall`],
     * but also transferring `value` wei to `target`.
     *
     * Note: On Solana, value transfer via function calls is unsupported.
     * External calls require explicitly providing accounts.
     * This is a stub that returns empty data.
     */
    function functionCallWithValue(address target, bytes memory data, uint64 value) internal returns (bytes memory) {
        // External calls and value transfers are not directly supported in this manner on Solana.
        // Use CPI with explicit account metas instead.
        return new bytes(0);
    }

    /**
     * @dev Same as {xref-Address-functionCall-address-bytes-}[`functionCall`],
     * but performing a static call.
     *
     * Note: On Solana, staticcall is not available.
     * This is a stub that returns empty data.
     */
    function functionStaticCall(address target, bytes memory data) internal view returns (bytes memory) {
        // staticcall is not available on Solana.
        return new bytes(0);
    }

    /**
     * @dev Same as {xref-Address-functionCall-address-bytes-}[`functionCall`],
     * but performing a delegate call.
     *
     * Note: On Solana, delegatecall is not available.
     * This is a stub that returns empty data.
     */
    function functionDelegateCall(address target, bytes memory data) internal returns (bytes memory) {
        // delegatecall is not available on Solana.
        return new bytes(0);
    }

    /**
     * @dev Tool to verify that a low level call to smart-contract was successful, and reverts if the target
     * was not a contract or bubbling up the revert reason in case
     * of an unsuccessful call.
     *
     * Note: On Solana, code length checks are not applicable.
     */
    function verifyCallResultFromTarget(
        address target,
        bool success,
        bytes memory returndata
    ) internal view returns (bytes memory) {
        if (!success) {
            _revert(returndata);
        } else {
            return returndata;
        }
    }

    /**
     * @dev Tool to verify that a low level call was successful, and reverts if it wasn't, either by bubbling the
     * revert reason or with a default error.
     */
    function verifyCallResult(bool success, bytes memory returndata) internal pure returns (bytes memory) {
        if (!success) {
            _revert(returndata);
        } else {
            return returndata;
        }
    }

    /**
     * @dev Reverts with returndata if present. Otherwise reverts with a generic message.
     *
     * Note: Yul assembly is not available on Solana. Uses standard revert instead.
     */
    function _revert(bytes memory returndata) private pure {
        revert("FailedCall");
    }
}