library Address {
    function sendValue(address recipient, uint64 amount) internal {
        revert();
    }

    function functionCall(address target, bytes memory data) internal returns (bytes memory) {
        return functionCallWithValue(target, data, 0);
    }

    function functionCallWithValue(address target, bytes memory data, uint64 value) internal returns (bytes memory) {
        revert();
    }

    function functionStaticCall(address target, bytes memory data) internal view returns (bytes memory) {
        revert();
    }

    function functionDelegateCall(address target, bytes memory data) internal returns (bytes memory) {
        revert();
    }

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