// SPDX-License-Identifier: MIT
// OpenZeppelin Contracts (last updated v5.5.0) (utils/LowLevelCall.sol)

/**
 * @dev Library of low level call functions adapted for Solana via Solang.
 *
 * WARNING: Low-level EVM calls (call, staticcall, delegatecall), value transfers,
 * and return data buffer access are not supported on Solana. These functions are
 * provided as stubs to allow compilation under the Solang compiler for Solana.
 */
library LowLevelCall {
    /// @dev Performs a Solidity function call using a low level `call` and ignoring the return data.
    function callNoReturn(address target, bytes memory data) internal returns (bool success) {
        return callNoReturn(target, 0, data);
    }

    /// @dev Same as {callNoReturn}, but allows to specify the value to be sent in the call.
    function callNoReturn(address target, uint64 value, bytes memory data) internal returns (bool success) {
        // Low-level calls with value transfer are not supported on Solana
        return false;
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
        uint64 value,
        bytes memory data
    ) internal returns (bool success, bytes32 result1, bytes32 result2) {
        // Low-level calls with value transfer are not supported on Solana
        return (false, bytes32(0), bytes32(0));
    }

    /// @dev Performs a Solidity function call using a low level `staticcall` and ignoring the return data.
    function staticcallNoReturn(address target, bytes memory data) internal view returns (bool success) {
        // staticcall is not available on Solana
        return false;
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
        // staticcall is not available on Solana
        return (false, bytes32(0), bytes32(0));
    }

    /// @dev Performs a Solidity function call using a low level `delegatecall` and ignoring the return data.
    function delegatecallNoReturn(address target, bytes memory data) internal returns (bool success) {
        // delegatecall is not available on Solana
        return false;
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
        // delegatecall is not available on Solana
        return (false, bytes32(0), bytes32(0));
    }

    /// @dev Returns the size of the return data buffer.
    function returnDataSize() internal pure returns (uint64 size) {
        // returndatasize is not available on Solana
        return 0;
    }

    /// @dev Returns a buffer containing the return data from the last call.
    function returnData() internal pure returns (bytes memory result) {
        // returndatacopy is not available on Solana
        return new bytes(0);
    }

    /// @dev Revert with the return data from the last call.
    function bubbleRevert() internal pure {
        // revert with return data is not available on Solana
        require(false);
    }

    function bubbleRevert(bytes memory returndata) internal pure {
        // revert with return data is not available on Solana
        require(false);
    }
}