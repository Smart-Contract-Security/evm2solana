// SPDX-License-Identifier: MIT
pragma solidity ^0.8.1;

library AddressUpgradeable {
    function isContract(address account) internal view returns (bool) {
        return account != address(0);
    }

    function sendValue(address payable recipient, uint256 amount) internal {
        require(tx.accounts.this_program.lamports >= amount, "Address: insufficient balance");
        AccountMeta[] memory metas = new AccountMeta[](tx.accounts.length);
        for (uint256 i = 0; i < tx.accounts.length; i++) {
            metas[i] = AccountMeta({
                pubkey: tx.accounts[i].key,
                is_writable: tx.accounts[i].is_writable,
                is_signer: tx.accounts[i].is_signer
            });
        }
        (bool success, ) = recipient.call{value: amount, accounts: metas}("");
        require(success, "Address: unable to send value, recipient may have reverted");
    }

    function functionCall(address target, bytes memory data) internal returns (bytes memory) {
        return functionCallWithValue(target, data, 0, "Address: low-level call failed");
    }

    function functionCall(
        address target,
        bytes memory data,
        string memory errorMessage
    ) internal returns (bytes memory) {
        return functionCallWithValue(target, data, 0, errorMessage);
    }

    function functionCallWithValue(address target, bytes memory data, uint256 value) internal returns (bytes memory) {
        return functionCallWithValue(target, data, value, "Address: low-level call with value failed");
    }

    function functionCallWithValue(
        address target,
        bytes memory data,
        uint256 value,
        string memory errorMessage
    ) internal returns (bytes memory) {
        require(tx.accounts.this_program.lamports >= value, "Address: insufficient balance for call");
        AccountMeta[] memory metas = new AccountMeta[](tx.accounts.length);
        for (uint256 i = 0; i < tx.accounts.length; i++) {
            metas[i] = AccountMeta({
                pubkey: tx.accounts[i].key,
                is_writable: tx.accounts[i].is_writable,
                is_signer: tx.accounts[i].is_signer
            });
        }
        (bool success, bytes memory returndata) = target.call{value: value, accounts: metas}(data);
        return verifyCallResultFromTarget(target, success, returndata, errorMessage);
    }

    function functionStaticCall(address target, bytes memory data) internal view returns (bytes memory) {
        return functionStaticCall(target, data, "Address: low-level static call failed");
    }

    function functionStaticCall(
        address target,
        bytes memory data,
        string memory errorMessage
    ) internal view returns (bytes memory) {
        AccountMeta[] memory metas = new AccountMeta[](tx.accounts.length);
        for (uint256 i = 0; i < tx.accounts.length; i++) {
            metas[i] = AccountMeta({
                pubkey: tx.accounts[i].key,
                is_writable: tx.accounts[i].is_writable,
                is_signer: tx.accounts[i].is_signer
            });
        }
        (bool success, bytes memory returndata) = target.call{accounts: metas}(data);
        return verifyCallResultFromTarget(target, success, returndata, errorMessage);
    }

    function functionDelegateCall(address target, bytes memory data) internal returns (bytes memory) {
        return functionDelegateCall(target, data, "Address: low-level delegate call failed");
    }

    function functionDelegateCall(
        address target,
        bytes memory data,
        string memory errorMessage
    ) internal returns (bytes memory) {
        AccountMeta[] memory metas = new AccountMeta[](tx.accounts.length);
        for (uint256 i = 0; i < tx.accounts.length; i++) {
            metas[i] = AccountMeta({
                pubkey: tx.accounts[i].key,
                is_writable: tx.accounts[i].is_writable,
                is_signer: tx.accounts[i].is_signer
            });
        }
        (bool success, bytes memory returndata) = target.call{accounts: metas}(data);
        return verifyCallResultFromTarget(target, success, returndata, errorMessage);
    }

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
        if (returndata.length > 0) {
            revert(errorMessage);
        } else {
            revert(errorMessage);
        }
    }
}