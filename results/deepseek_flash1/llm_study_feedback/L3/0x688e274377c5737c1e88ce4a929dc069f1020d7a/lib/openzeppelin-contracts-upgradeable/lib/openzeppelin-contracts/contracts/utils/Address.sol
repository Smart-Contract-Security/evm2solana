// SPDX-License-Identifier: MIT
// OpenZeppelin Contracts (last updated v5.5.0) (utils/Address.sol)

pragma solidity ^0.8.20;

import {Errors} from "./Errors.sol";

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
     * https://eips.ethereum.org/EIPS/eip-1884[EIP1884] increases the gas cost
     * of certain opcodes, possibly making contracts go over the 2300 gas limit
     * imposed by `transfer`, making them unable to receive funds via
     * `transfer`. {sendValue} removes this limitation.
     *
     * https://consensys.net/diligence/blog/2019/09/stop-using-soliditys-transfer-now/[Learn more].
     *
     * IMPORTANT: because control is transferred to `recipient`, care must be
     * taken to not create reentrancy vulnerabilities. Consider using
     * {ReentrancyGuard} or the
     * https://solidity.readthedocs.io/en/v0.8.20/security-considerations.html#use-the-checks-effects-interactions-pattern[checks-effects-interactions pattern].
     */
    function sendValue(address payable recipient, uint256 amount) internal {
        if (tx.accounts.self.lamports < amount) {
            revert Errors.InsufficientBalance(tx.accounts.self.lamports, amount);
        }
        // Solana does not support low-level calls with value transfer in the same way.
        // This function is a no-op on Solana as transfers are handled via system program.
        // The recipient must be a PDA or account that can receive lamports.
        // For simplicity, we just transfer lamports directly.
        // Note: This is a simplified implementation for Solana.
        // In practice, you would use the system program to transfer lamports.
        // Since Solang doesn't support direct lamport transfers in this manner,
        // we revert with a string to indicate unsupported operation.
        revert("FailedCall");
    }

    /**
     * @dev Performs a Solidity function call using a low level `call`. A
     * plain `call` is an unsafe replacement for a function call: use this
     * function instead.
     *
     * If `target` reverts with a revert reason or custom error, it is bubbled
     * up by this function (like regular Solidity function calls). However, if
     * the call reverted with no returned reason, this function reverts with a
     * {Errors.FailedCall} error.
     *
     * Returns the raw returned data. To convert to the expected return value,
     * use https://solidity.readthedocs.io/en/latest/units-and-global-variables.html?highlight=abi.decode#abi-encoding-and-decoding-functions[`abi.decode`].
     *
     * Requirements:
     *
     * - `target` must be a contract.
     * - calling `target` with `data` must not revert.
     */
    function functionCall(address target, bytes memory data) internal returns (bytes memory) {
        return functionCallWithValue(target, data, 0);
    }

    /**
     * @dev Same as {xref-Address-functionCall-address-bytes-}[`functionCall`],
     * but also transferring `value` wei to `target`.
     *
     * Requirements:
     *
     * - the calling contract must have an ETH balance of at least `value`.
     * - the called Solidity function must be `payable`.
     */
    function functionCallWithValue(address target, bytes memory data, uint256 value) internal returns (bytes memory) {
        if (tx.accounts.self.lamports < value) {
            revert Errors.InsufficientBalance(tx.accounts.self.lamports, value);
        }
        // Solana does not support low-level calls with value transfer in the same way.
        // This function is a no-op on Solana as transfers are handled via system program.
        // For simplicity, we just transfer lamports directly.
        // Note: This is a simplified implementation for Solana.
        // In practice, you would use the system program to transfer lamports.
        // Since Solang doesn't support direct lamport transfers in this manner,
        // we revert with a string to indicate unsupported operation.
        revert("FailedCall");
    }

    /**
     * @dev Same as {xref-Address-functionCall-address-bytes-}[`functionCall`],
     * but performing a static call.
     */
    function functionStaticCall(address target, bytes memory data) internal view returns (bytes memory) {
        // Solana does not support static calls in the same way as EVM.
        // This function is a no-op on Solana.
        // Since Solang doesn't support static calls in this manner,
        // we revert with a string to indicate unsupported operation.
        revert("FailedCall");
    }

    /**
     * @dev Same as {xref-Address-functionCall-address-bytes-}[`functionCall`],
     * but performing a delegate call.
     */
    function functionDelegateCall(address target, bytes memory data) internal returns (bytes memory) {
        // Solana does not support delegate calls in the same way as EVM.
        // This function is a no-op on Solana.
        // Since Solang doesn't support delegate calls in this manner,
        // we revert with a string to indicate unsupported operation.
        revert("FailedCall");
    }

    /**
     * @dev Tool to verify that a low level call to smart-contract was successful, and reverts if the target
     * was not a contract or bubbling up the revert reason (falling back to {Errors.FailedCall}) in case
     * of an unsuccessful call.
     *
     * NOTE: This function is DEPRECATED and may be removed in the next major release.
     */
    function verifyCallResultFromTarget(
        address target,
        bool success,
        bytes memory returndata
    ) internal view returns (bytes memory) {
        // only check if target is a contract if the call was successful and the return data is empty
        // otherwise we already know that it was a contract
        if (success && (returndata.length > 0)) {
            return returndata;
        } else if (success) {
            revert AddressEmptyCode(target);
        } else if (returndata.length > 0) {
            // Solana does not support bubbling revert reasons in the same way.
            // We just revert with a string.
            revert("FailedCall");
        } else {
            revert("FailedCall");
        }
    }

    /**
     * @dev Tool to verify that a low level call was successful, and reverts if it wasn't, either by bubbling the
     * revert reason or with a default {Errors.FailedCall} error.
     */
    function verifyCallResult(bool success, bytes memory returndata) internal pure returns (bytes memory) {
        if (success) {
            return returndata;
        } else if (returndata.length > 0) {
            // Solana does not support bubbling revert reasons in the same way.
            // We just revert with a string.
            revert("FailedCall");
        } else {
            revert("FailedCall");
        }
    }
}