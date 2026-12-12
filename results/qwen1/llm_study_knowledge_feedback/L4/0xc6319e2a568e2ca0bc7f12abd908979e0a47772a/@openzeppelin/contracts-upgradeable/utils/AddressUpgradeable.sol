// SPDX-License-Identifier: MIT
// OpenZeppelin Contracts (last updated v4.9.0) (utils/Address.sol)
// Ported for Solana via Solang

import 'solana';

/**
 * @dev Collection of functions related to the address type
 */
library AddressUpgradeable {
    /**
     * @dev Returns true if `account` is a contract (executable program account).
     * On Solana, this checks whether the account's owner is not the system program.
     * Note: Requires the account to be passed via instruction accounts.
     */
    function isContract(address account) internal view returns (bool) {
        for (uint64 i = 0; i < tx.accounts.length; i++) {
            if (tx.accounts[i].key == account) {
                return tx.accounts[i].owner != address"11111111111111111111111111111111";
            }
        }
        return false;
    }

    /**
     * @dev Replacement for Solidity's `transfer`: sends `amount` lamports to
     * `recipient`.
     * Note: Value transfer via function calls is unsupported on Solana.
     * This uses direct lamport manipulation instead.
     */
    function sendValue(address recipient, uint64 amount) internal {
        AccountInfo senderInfo;
        bool foundSender = false;
        for (uint64 i = 0; i < tx.accounts.length; i++) {
            if (tx.accounts[i].key == tx.accounts.dataAccount.key) {
                senderInfo = tx.accounts[i];
                foundSender = true;
                break;
            }
        }
        require(foundSender && senderInfo.lamports >= amount, "Address: insufficient balance");
        senderInfo.lamports -= amount;

        bool foundRecipient = false;
        for (uint64 i = 0; i < tx.accounts.length; i++) {
            if (tx.accounts[i].key == recipient) {
                tx.accounts[i].lamports += amount;
                foundRecipient = true;
                break;
            }
        }
        require(foundRecipient, "Address: recipient not found");
    }

    /**
     * @dev Performs a function call using a low level `call`.
     * Note: On Solana, external calls require explicitly providing accounts.
     * This is a stub that reverts since raw calls are not supported.
     */
    function functionCall(address target, bytes memory data) internal returns (bytes memory) {
        return functionCallWithValue(target, data, 0, "Address: low-level call failed");
    }

    /**
     * @dev Same as functionCall, but with errorMessage as a fallback revert reason.
     */
    function functionCall(
        address target,
        bytes memory data,
        string memory errorMessage
    ) internal returns (bytes memory) {
        return functionCallWithValue(target, data, 0, errorMessage);
    }

    /**
     * @dev Same as functionCall, but also transferring value to target.
     * Note: Value transfer via function calls is unsupported on Solana.
     */
    function functionCallWithValue(address target, bytes memory data, uint64 value) internal returns (bytes memory) {
        return functionCallWithValue(target, data, value, "Address: low-level call with value failed");
    }

    /**
     * @dev Same as functionCallWithValue, but with errorMessage as a fallback revert reason.
     * Note: Raw calls with value are not supported on Solana.
     */
    function functionCallWithValue(
        address target,
        bytes memory data,
        uint64 value,
        string memory errorMessage
    ) internal returns (bytes memory) {
        require(false, "Address: raw calls with value not supported on Solana");
        return "";
    }

    /**
     * @dev Same as functionCall, but performing a static call.
     * Note: staticcall is not available on Solana.
     */
    function functionStaticCall(address target, bytes memory data) internal view returns (bytes memory) {
        return functionStaticCall(target, data, "Address: low-level static call failed");
    }

    /**
     * @dev Same as functionCall, but performing a static call.
     * Note: staticcall is not available on Solana.
     */
    function functionStaticCall(
        address target,
        bytes memory data,
        string memory errorMessage
    ) internal view returns (bytes memory) {
        require(false, "Address: staticcall not supported on Solana");
        return "";
    }

    /**
     * @dev Same as functionCall, but performing a delegate call.
     * Note: delegatecall is not available on Solana.
     */
    function functionDelegateCall(address target, bytes memory data) internal returns (bytes memory) {
        return functionDelegateCall(target, data, "Address: low-level delegate call failed");
    }

    /**
     * @dev Same as functionCall, but performing a delegate call.
     * Note: delegatecall is not available on Solana.
     */
    function functionDelegateCall(
        address target,
        bytes memory data,
        string memory errorMessage
    ) internal returns (bytes memory) {
        require(false, "Address: delegatecall not supported on Solana");
        return "";
    }

    /**
     * @dev Tool to verify that a low level call to smart-contract was successful.
     * Adapted for Solana where raw calls are not used.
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
        // Yul assembly is not supported on Solana (no mload/revert builtins).
        // Simply revert with the error message.
        require(false, errorMessage);
    }
}