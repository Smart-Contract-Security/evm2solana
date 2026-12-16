// SPDX-License-Identifier: MIT
// OpenZeppelin Contracts (last updated v5.0.0) (utils/Address.sol)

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
        if (tx.accounts.this_program.lamports < amount) {
            revert("AddressInsufficientBalance");
        }

        AccountMeta[] memory metas = new AccountMeta[](tx.accounts.length);
        for (uint i = 0; i < tx.accounts.length; i++) {
            metas[i] = AccountMeta({
                pubkey: tx.accounts[i].key,
                is_writable: tx.accounts[i].is_writable,
                is_signer: tx.accounts[i].is_signer
            });
        }

        (bool success, ) = recipient.call{accounts: metas, value: amount}("");
        if (!success) {
            revert("FailedInnerCall");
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
        if (tx.accounts.this_program.lamports < value) {
            revert("AddressInsufficientBalance");
        }

        AccountMeta[] memory metas = new AccountMeta[](tx.accounts.length);
        for (uint i = 0; i < tx.accounts.length; i++) {
            metas[i] = AccountMeta({
                pubkey: tx.accounts[i].key,
                is_writable: tx.accounts[i].is_writable,
                is_signer: tx.accounts[i].is_signer
            });
        }

        (bool success, bytes memory returndata) = target.call{accounts: metas, value: value}(data);
        return verifyCallResultFromTarget(target, success, returndata);
    }

    /**
     * @dev Same as {xref-Address-functionCall-address-bytes-}[`functionCall`],
     * but performing a static call. Not supported on Solana, falls back to regular call.
     */
    function functionStaticCall(address target, bytes memory data) internal view returns (bytes memory) {
        AccountMeta[] memory metas = new AccountMeta[](tx.accounts.length);
        for (uint i = 0; i < tx.accounts.length; i++) {
            metas[i] = AccountMeta({
                pubkey: tx.accounts[i].key,
                is_writable: tx.accounts[i].is_writable,
                is_signer: tx.accounts[i].is_signer
            });
        }

        (bool success, bytes memory returndata) = target.call{accounts: metas}(data);
        return verifyCallResultFromTarget(target, success, returndata);
    }

    /**
     * @dev Same as {xref-Address-functionCall-address-bytes-}[`functionCall`],
     * but performing a delegate call. Not supported on Solana, falls back to regular call.
     */
    function functionDelegateCall(address target, bytes memory data) internal returns (bytes memory) {
        AccountMeta[] memory metas = new AccountMeta[](tx.accounts.length);
        for (uint i = 0; i < tx.accounts.length; i++) {
            metas[i] = AccountMeta({
                pubkey: tx.accounts[i].key,
                is_writable: tx.accounts[i].is_writable,
                is_signer: tx.accounts[i].is_signer
            });
        }

        (bool success, bytes memory returndata) = target.call{accounts: metas}(data);
        return verifyCallResultFromTarget(target, success, returndata);
    }

    /**
     * @dev Tool to verify that a low level call to smart-contract was successful.
     */
    function verifyCallResultFromTarget(
        address target,
        bool success,
        bytes memory returndata
    ) internal view returns (bytes memory) {
        if (!success) {
            _revert(returndata);
        } else {
            if (returndata.length == 0) {
                revert("AddressEmptyCode");
            }
            return returndata;
        }
    }

    /**
     * @dev Tool to verify that a low level call was successful.
     */
    function verifyCallResult(bool success, bytes memory returndata) internal pure returns (bytes memory) {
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
        if (returndata.length > 0) {
            revert("FailedInnerCall");
        } else {
            revert("FailedInnerCall");
        }
    }
}