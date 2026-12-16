library Address {
    function sendValue(address recipient, uint64 amount) internal pure {
        revert();
    }

    function functionCall(address target, bytes memory data) internal pure returns (bytes memory) {
        return functionCallWithValue(target, data, 0);
    }

    function functionCallWithValue(address target, bytes memory data, uint64 value) internal pure returns (bytes memory) {
        revert();
    }

    function functionStaticCall(address target, bytes memory data) internal pure returns (bytes memory) {
        revert();
    }

    function functionDelegateCall(address target, bytes memory data) internal pure returns (bytes memory) {
        revert();
    }

    function verifyCallResultFromTarget(
        address target,
        bool success,
        bytes memory returndata
    ) internal pure returns (bytes memory) {
        if (success) {
            return returndata;
        } else {
            revert();
        }
    }

    function verifyCallResult(bool success, bytes memory returndata) internal pure returns (bytes memory) {
        if (success) {
            return returndata;
        } else {
            revert();
        }
    }
}