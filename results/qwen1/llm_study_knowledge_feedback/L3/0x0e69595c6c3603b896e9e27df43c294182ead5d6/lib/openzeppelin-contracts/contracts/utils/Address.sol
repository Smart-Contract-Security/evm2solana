library Address {
    function sendValue(address recipient, uint64 amount) internal {
        // Value transfer via function calls is unsupported on Solana.
        // Use SPL Token or system program transfers instead.
        revert();
    }

    function functionCall(address target, bytes memory data) internal returns (bytes memory) {
        return functionCallWithValue(target, data, 0);
    }

    function functionCallWithValue(address target, bytes memory data, uint64 value) internal returns (bytes memory) {
        // Value transfer and low-level calls are unsupported on Solana.
        // External calls require explicit account annotations.
        revert();
    }

    function functionStaticCall(address target, bytes memory data) internal view returns (bytes memory) {
        // Low-level staticcall is not available on Solana.
        revert();
    }

    function verifyCallResult(bool success, bytes memory returndata) internal pure returns (bytes memory) {
        if (!success) {
            revert();
        } else {
            return returndata;
        }
    }
}