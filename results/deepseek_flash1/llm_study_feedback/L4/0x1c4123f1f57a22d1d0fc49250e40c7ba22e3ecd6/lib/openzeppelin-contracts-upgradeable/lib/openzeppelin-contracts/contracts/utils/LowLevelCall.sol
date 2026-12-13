// SPDX-License-Identifier: MIT
// OpenZeppelin Contracts (last updated v5.5.0) (utils/LowLevelCall.sol)

pragma solidity ^0.8.20;

/**
 * @dev Library of low level call functions that implement different calling strategies to deal with the return data.
 *
 * WARNING: Using this library requires an advanced understanding of Solidity and how the EVM works. It is recommended
 * to use the {Address} library instead.
 */
library LowLevelCall {
    /// @dev Performs a Solidity function call using a low level `call` and ignoring the return data.
    function callNoReturn(address target, bytes memory data) internal returns (bool success) {
        return callNoReturn(target, 0, data);
    }

    /// @dev Same as {callNoReturn}, but allows to specify the value to be sent in the call.
    function callNoReturn(address target, uint256 value, bytes memory data) internal returns (bool success) {
        // Solana does not support low-level calls with arbitrary data and value in the same way as EVM.
        // This function is a no-op that returns false, as cross-program invocation is not supported in this context.
        success = false;
    }

    /// @dev Performs a Solidity function call using a low level `call` and returns the first 64 bytes of the result
    /// in the scratch space of memory. Useful for functions that return a tuple of single-word values.
    ///
    /// WARNING: Do not assume that the results are zero if `success` is false. Memory can be already allocated
    /// and this function doesn't zero it out.
    function callReturn64Bytes(
        address target,
        bytes memory data
    ) internal returns (bool success, bytes32 result1, bytes32 result2) {
        return callReturn64Bytes(target, 0, data);
    }

    /// @dev Same as {callReturnBytes32Pair}, but allows to specify the value to be sent in the call.
    function callReturn64Bytes(
        address target,
        uint256 value,
        bytes memory data
    ) internal returns (bool success, bytes32 result1, bytes32 result2) {
        // Solana does not support low-level calls with arbitrary data and value in the same way as EVM.
        // This function is a no-op that returns false and zero results, as cross-program invocation is not supported in this context.
        success = false;
        result1 = bytes32(0);
        result2 = bytes32(0);
    }

    /// @dev Performs a Solidity function call using a low level `staticcall` and ignoring the return data.
    function staticcallNoReturn(address target, bytes memory data) internal view returns (bool success) {
        // Solana does not support low-level static calls in the same way as EVM.
        // This function is a no-op that returns false, as cross-program invocation is not supported in this context.
        success = false;
    }

    /// @dev Performs a Solidity function call using a low level `staticcall` and returns the first 64 bytes of the result
    /// in the scratch space of memory. Useful for functions that return a tuple of single-word values.
    ///
    /// WARNING: Do not assume that the results are zero if `success` is false. Memory can be already allocated
    /// and this function doesn't zero it out.
    function staticcallReturn64Bytes(
        address target,
        bytes memory data
    ) internal view returns (bool success, bytes32 result1, bytes32 result2) {
        // Solana does not support low-level static calls in the same way as EVM.
        // This function is a no-op that returns false and zero results, as cross-program invocation is not supported in this context.
        success = false;
        result1 = bytes32(0);
        result2 = bytes32(0);
    }

    /// @dev Performs a Solidity function call using a low level `delegatecall` and ignoring the return data.
    function delegatecallNoReturn(address target, bytes memory data) internal returns (bool success) {
        // Solana does not support low-level delegate calls in the same way as EVM.
        // This function is a no-op that returns false, as cross-program invocation is not supported in this context.
        success = false;
    }

    /// @dev Performs a Solidity function call using a low level `delegatecall` and returns the first 64 bytes of the result
    /// in the scratch space of memory. Useful for functions that return a tuple of single-word values.
    ///
    /// WARNING: Do not assume that the results are zero if `success` is false. Memory can be already allocated
    /// and this function doesn't zero it out.
    function delegatecallReturn64Bytes(
        address target,
        bytes memory data
    ) internal returns (bool success, bytes32 result1, bytes32 result2) {
        // Solana does not support low-level delegate calls in the same way as EVM.
        // This function is a no-op that returns false and zero results, as cross-program invocation is not supported in this context.
        success = false;
        result1 = bytes32(0);
        result2 = bytes32(0);
    }

    /// @dev Returns the size of the return data buffer.
    function returnDataSize() internal pure returns (uint256 size) {
        // Solana does not have a return data buffer in the same way as EVM.
        // This function returns 0 as there is no return data available.
        size = 0;
    }

    /// @dev Returns a buffer containing the return data from the last call.
    function returnData() internal pure returns (bytes memory result) {
        // Solana does not have a return data buffer in the same way as EVM.
        // This function returns an empty bytes array as there is no return data available.
        result = new bytes(0);
    }

    /// @dev Revert with the return data from the last call.
    function bubbleRevert() internal pure {
        // Solana does not have a return data buffer in the same way as EVM.
        // This function reverts with a generic error message.
        revert("LowLevelCall: no return data available");
    }

    function bubbleRevert(bytes memory returndata) internal pure {
        // Solana does not support reverting with arbitrary data in the same way as EVM.
        // This function reverts with a generic error message.
        revert("LowLevelCall: revert with data");
    }
}