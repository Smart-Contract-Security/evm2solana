// SPDX-License-Identifier: MIT
// OpenZeppelin Contracts (last updated v5.2.0) (utils/Address.sol)

/**
 * @dev Collection of functions related to the address type
 */
library Address {
    /**
     * @dev There's no code at `target` (it is not a contract).
     */
    error AddressEmptyCode(address target);

    /**
     * @dev Replacement for Solidity's `transfer`: sends `amount` wei to
     * `recipient`, forwarding all available gas and reverting on errors.
     *
     * Note: Value transfer via function calls is unsupported on Solana.
     * The amount parameter is kept for interface compatibility but has no effect.
     */
    function sendValue(address recipient, uint64 amount) internal {
        // Value transfer via low-level call is not supported on Solana.
        // Use SPL Token or system program transfers instead.
        revert();
    }

    /**
     * @dev Performs a Solidity function call using a low level `call`. A
     * plain `call` is an unsafe replacement for a function call: use this
     * function instead.
     *
     * Note: On Solana, external calls require explicit account annotations.
     * This stub is provided for compilation compatibility only.
     */
    function functionCall(address target, bytes memory data) internal returns (bytes memory) {
        return functionCallWithValue(target, data, 0);
    }

    /**
     * @dev Same as {xref-Address-functionCall-address-bytes-}[`functionCall`],
     * but also transferring `value` wei to `target`.
     *
     * Note: Value transfer via function calls is unsupported on Solana.
     */
    function functionCallWithValue(address target, bytes memory data, uint64 value) internal returns (bytes memory) {
        // External calls with value are not supported on Solana.
        revert();
    }

    /**
     * @dev Same as {xref-Address-functionCall-address-bytes-}[`functionCall`],
     * but performing a static call.
     *
     * Note: staticcall is not available on Solana.
     */
    function functionStaticCall(address target, bytes memory data) internal view returns (bytes memory) {
        // staticcall is not available on Solana.
        revert();
    }

    /**
     * @dev Same as {xref-Address-functionCall-address-bytes-}[`functionCall`],
     * but performing a delegate call.
     *
     * Note: delegatecall is not available on Solana.
     */
    function functionDelegateCall(address target, bytes memory data) internal returns (bytes memory) {
        // delegatecall is not available on Solana.
        revert();
    }

    /**
     * @dev Tool to verify that a low level call to smart-contract was successful, and reverts if the target
     * was not a contract or bubbling up the revert reason in case
     * of an unsuccessful call.
     *
     * Note: target.code.length is not available on Solana.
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
     * revert reason or with a default revert.
     */
    function verifyCallResult(bool success, bytes memory returndata) internal pure returns (bytes memory) {
        if (!success) {
            _revert(returndata);
        } else {
            return returndata;
        }
    }

    /**
     * @dev Reverts with returndata if present. Otherwise reverts.
     *
     * Note: Assembly revert is not available on Solana. Falls back to plain revert.
     */
    function _revert(bytes memory returndata) private pure {
        revert();
    }
}