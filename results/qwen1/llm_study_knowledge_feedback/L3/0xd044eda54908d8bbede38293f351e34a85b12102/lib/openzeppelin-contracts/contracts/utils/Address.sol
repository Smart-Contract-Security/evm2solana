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
        // Low-level calls with value are not supported on Solana.
        revert();
    }

    function functionStaticCall(address target, bytes memory data) internal view returns (bytes memory) {
        // Static calls are not available on Solana.
        revert();
    }

    function verifyCallResultFromTarget(
        address target,
        bool success,
        bytes memory returndata
    ) internal pure returns (bytes memory) {
        if (!success) {
            _revert(returndata);
        } else {
            return returndata;
        }
    }

    function verifyCallResult(bool success, bytes memory returndata) internal pure returns (bytes memory) {
        if (!success) {
            _revert(returndata);
        } else {
            return returndata;
        }
    }

    function _revert(bytes memory returndata) private pure {
        revert();
    }
}