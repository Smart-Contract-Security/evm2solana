// SPDX-License-Identifier: MIT

library Address {
    function isContract(address account) internal view returns (bool) {
        // On Solana, there is no extcodesize. Instead, we can check if the account
        // is owned by a program (i.e., it's a program account) or has data.
        // For simplicity, we return false as there's no direct equivalent.
        return false;
    }

    function sendValue(address payable recipient, uint256 amount) internal {
        // On Solana, value transfer is not supported in the same way.
        // This function is a no-op or should be adapted for SPL token transfers.
        // For now, we just require the balance check.
        require(tx.accounts.self.lamports >= amount, "Address: insufficient balance");
    }

    function functionCall(address target, bytes memory data) internal returns (bytes memory) {
        return functionCall(target, data, "Address: low-level call failed");
    }

    function functionCall(address target, bytes memory data, string memory errorMessage) internal returns (bytes memory) {
        return functionCallWithValue(target, data, 0, errorMessage);
    }

    function functionCallWithValue(address target, bytes memory data, uint256 value) internal returns (bytes memory) {
        return functionCallWithValue(target, data, value, "Address: low-level call with value failed");
    }

    function functionCallWithValue(address target, bytes memory data, uint256 value, string memory errorMessage) internal returns (bytes memory) {
        require(tx.accounts.self.lamports >= value, "Address: insufficient balance for call");
        require(isContract(target), "Address: call to non-contract");

        // On Solana, external calls require explicit account management.
        // This is a simplified version that doesn't actually perform the call.
        // In practice, you'd need to use Solana's cross-program invocation.
        return "";
    }

    function functionStaticCall(address target, bytes memory data) internal view returns (bytes memory) {
        return functionStaticCall(target, data, "Address: low-level static call failed");
    }

    function functionStaticCall(address target, bytes memory data, string memory errorMessage) internal view returns (bytes memory) {
        require(isContract(target), "Address: static call to non-contract");

        // On Solana, static calls are not directly supported.
        // This is a simplified version that doesn't actually perform the call.
        return "";
    }

    function functionDelegateCall(address target, bytes memory data) internal returns (bytes memory) {
        return functionDelegateCall(target, data, "Address: low-level delegate call failed");
    }

    function functionDelegateCall(address target, bytes memory data, string memory errorMessage) internal returns (bytes memory) {
        require(isContract(target), "Address: delegate call to non-contract");

        // On Solana, delegate calls are not supported.
        // This is a simplified version that doesn't actually perform the call.
        return "";
    }

    function _verifyCallResult(bool success, bytes memory returndata, string memory errorMessage) private pure returns(bytes memory) {
        if (success) {
            return returndata;
        } else {
            // On Solana, revert with error message is not supported in the same way.
            // We just return empty bytes or handle errors differently.
            return "";
        }
    }
}