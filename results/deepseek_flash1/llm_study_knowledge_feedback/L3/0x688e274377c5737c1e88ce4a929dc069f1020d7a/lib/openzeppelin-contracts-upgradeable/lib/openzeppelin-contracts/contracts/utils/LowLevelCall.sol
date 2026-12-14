library LowLevelCall {
    /// @dev Performs a Solidity function call using a low level `call` and ignoring the return data.
    function callNoReturn(address target, bytes memory data) internal returns (bool success) {
        return callNoReturn(target, 0, data);
    }

    /// @dev Same as {callNoReturn-address-bytes}, but allows specifying the value to be sent in the call.
    function callNoReturn(address target, uint256 value, bytes memory data) internal returns (bool success) {
        // Solana does not support low-level calls with value transfer
        // This function is not supported on Solana
        revert("LowLevelCall: callNoReturn not supported on Solana");
    }

    /// @dev Performs a Solidity function call using a low level `call` and returns the first 64 bytes of the result
    /// in the scratch space of memory. Useful for functions that return a tuple with two single-word values.
    ///
    /// WARNING: Do not assume that the results are zero if `success` is false. Memory can be already allocated
    /// and this function doesn't zero it out.
    function callReturn64Bytes(
        address target,
        bytes memory data
    ) internal returns (bool success, bytes32 result1, bytes32 result2) {
        return callReturn64Bytes(target, 0, data);
    }

    /// @dev Same as {callReturn64Bytes-address-bytes}, but allows specifying the value to be sent in the call.
    function callReturn64Bytes(
        address target,
        uint256 value,
        bytes memory data
    ) internal returns (bool success, bytes32 result1, bytes32 result2) {
        // Solana does not support low-level calls with value transfer
        // This function is not supported on Solana
        revert("LowLevelCall: callReturn64Bytes not supported on Solana");
    }

    /// @dev Performs a Solidity function call using a low level `staticcall` and ignoring the return data.
    function staticcallNoReturn(address target, bytes memory data) internal view returns (bool success) {
        // Solana does not support staticcall
        // This function is not supported on Solana
        revert("LowLevelCall: staticcallNoReturn not supported on Solana");
    }

    /// @dev Performs a Solidity function call using a low level `staticcall` and returns the first 64 bytes of the result
    /// in the scratch space of memory. Useful for functions that return a tuple with two single-word values.
    ///
    /// WARNING: Do not assume that the results are zero if `success` is false. Memory can be already allocated
    /// and this function doesn't zero it out.
    function staticcallReturn64Bytes(
        address target,
        bytes memory data
    ) internal view returns (bool success, bytes32 result1, bytes32 result2) {
        // Solana does not support staticcall
        // This function is not supported on Solana
        revert("LowLevelCall: staticcallReturn64Bytes not supported on Solana");
    }

    /// @dev Performs a Solidity function call using a low level `delegatecall` and ignoring the return data.
    function delegatecallNoReturn(address target, bytes memory data) internal returns (bool success) {
        // Solana does not support delegatecall
        // This function is not supported on Solana
        revert("LowLevelCall: delegatecallNoReturn not supported on Solana");
    }

    /// @dev Performs a Solidity function call using a low level `delegatecall` and returns the first 64 bytes of the result
    /// in the scratch space of memory. Useful for functions that return a tuple with two single-word values.
    ///
    /// WARNING: Do not assume that the results are zero if `success` is false. Memory can be already allocated
    /// and this function doesn't zero it out.
    function delegatecallReturn64Bytes(
        address target,
        bytes memory data
    ) internal returns (bool success, bytes32 result1, bytes32 result2) {
        // Solana does not support delegatecall
        // This function is not supported on Solana
        revert("LowLevelCall: delegatecallReturn64Bytes not supported on Solana");
    }

    /// @dev Returns the size of the return data buffer.
    function returnDataSize() internal pure returns (uint256 size) {
        // Solana does not have returndatasize
        // This function is not supported on Solana
        revert("LowLevelCall: returnDataSize not supported on Solana");
    }

    /// @dev Returns a buffer containing the return data from the last call.
    function returnData() internal pure returns (bytes memory result) {
        // Solana does not have returndatacopy
        // This function is not supported on Solana
        revert("LowLevelCall: returnData not supported on Solana");
    }

    /// @dev Revert with the return data from the last call.
    function bubbleRevert() internal pure {
        // Solana does not have returndatacopy
        // This function is not supported on Solana
        revert("LowLevelCall: bubbleRevert not supported on Solana");
    }

    function bubbleRevert(bytes memory returndata) internal pure {
        // Solana does not support reverting with arbitrary data
        // This function is not supported on Solana
        revert("LowLevelCall: bubbleRevert(bytes) not supported on Solana");
    }
}