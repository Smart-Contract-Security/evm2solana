// SPDX-License-Identifier: MIT
// OpenZeppelin Contracts (last updated v4.9.0) (utils/Address.sol)
// Ported for Solana via Solang

import 'solana';

/**
 * @dev Collection of functions related to the address type
 */
library Address {
    /**
     * @dev Returns true if `account` is a contract (executable program on Solana).
     */
    function isContract(address account) internal view returns (bool) {
        AccountInfo info = getAccountInfo(account);
        return info.executable;
    }

    /**
     * @dev Replacement for Solidity's `transfer`.
     * Note: Value transfer via function calls is unsupported on Solana.
     * This function is a no-op stub to allow compilation.
     */
    function sendValue(address recipient, uint64 amount) internal {
        // Value transfer via low-level call is not supported on Solana.
        // Use SPL Token or system program transfers instead.
    }

    /**
     * @dev Performs a function call using a low level `call`.
     * Note: Low-level calls with value are not supported on Solana.
     */
    function functionCall(address target, bytes memory data) internal returns (bytes memory) {
        return functionCallWithValue(target, data, 0, "Address: low-level call failed");
    }

    /**
     * @dev Same as `functionCall`, but with `errorMessage` as a fallback revert reason when `target` reverts.
     */
    function functionCall(
        address target,
        bytes memory data,
        string memory errorMessage
    ) internal returns (bytes memory) {
        return functionCallWithValue(target, data, 0, errorMessage);
    }

    /**
     * @dev Same as `functionCall`, but also transferring `value` to `target`.
     * Note: Value transfer via external calls is unsupported on Solana.
     */
    function functionCallWithValue(address target, bytes memory data, uint64 value) internal returns (bytes memory) {
        return functionCallWithValue(target, data, value, "Address: low-level call with value failed");
    }

    /**
     * @dev Same as `functionCallWithValue`, but with `errorMessage` as a fallback revert reason.
     * Note: External calls require explicit accounts on Solana. This is a stub.
     */
    function functionCallWithValue(
        address target,
        bytes memory data,
        uint64 value,
        string memory errorMessage
    ) internal returns (bytes memory) {
        // Low-level calls with value and arbitrary data are not directly supported on Solana.
        // External calls require explicitly providing the necessary accounts.
        revert();
    }

    /**
     * @dev Same as `functionCall`, but performing a static call.
     * Note: staticcall is not available on Solana.
     */
    function functionStaticCall(address target, bytes memory data) internal view returns (bytes memory) {
        return functionStaticCall(target, data, "Address: low-level static call failed");
    }

    /**
     * @dev Same as `functionCall`, but performing a static call.
     * Note: staticcall is not available on Solana.
     */
    function functionStaticCall(
        address target,
        bytes memory data,
        string memory errorMessage
    ) internal view returns (bytes memory) {
        // staticcall is not available on Solana.
        revert();
    }

    /**
     * @dev Same as `functionCall`, but performing a delegate call.
     * Note: delegatecall is not available on Solana.
     */
    function functionDelegateCall(address target, bytes memory data) internal returns (bytes memory) {
        return functionDelegateCall(target, data, "Address: low-level delegate call failed");
    }

    /**
     * @dev Same as `functionCall`, but performing a delegate call.
     * Note: delegatecall is not available on Solana.
     */
    function functionDelegateCall(
        address target,
        bytes memory data,
        string memory errorMessage
    ) internal returns (bytes memory) {
        // delegatecall is not available on Solana.
        revert();
    }

    /**
     * @dev Tool to verify that a low level call to smart-contract was successful.
     * Note: Adapted for Solana where low-level calls differ significantly.
     */
    function verifyCallResultFromTarget(
        address target,
        bool success,
        bytes memory returndata,
        string memory errorMessage
    ) internal view returns (bytes memory) {
        if (success) {
            if (returndata.length == 0) {
                require(isContract(target), "Address: call to non-contract");
            }
            return returndata;
        } else {
            _revert(returndata, errorMessage);
        }
    }

    /**
     * @dev Tool to verify that a low level call was successful.
     */
    function verifyCallResult(
        bool success,
        bytes memory returndata,
        string memory errorMessage
    ) internal pure returns (bytes memory) {
        if (success) {
            return returndata;
        } else {
            _revert(returndata, errorMessage);
        }
    }

    function _revert(bytes memory returndata, string memory errorMessage) private pure {
        // Yul assembly builtins like mload and revert(p, s) are unavailable on Solana.
        // Reverting with error messages is not yet working for Solana.
        revert();
    }
}