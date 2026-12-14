// SPDX-License-Identifier: MIT
// OpenZeppelin Contracts (last updated v5.6.0) (utils/LowLevelCall.sol)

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

    /// @dev Same as {callNoReturn-address-bytes}, but allows specifying the value to be sent in the call.
    function callNoReturn(address target, uint256 value, bytes memory data) internal returns (bool success) {
        // On Solana, external calls require the target program to be specified
        // and the accounts to be passed explicitly. This is a simplified version
        // that returns false as external calls with arbitrary data are not supported
        // in the same way as on EVM.
        success = false;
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
        // On Solana, external calls require the target program to be specified
        // and the accounts to be passed explicitly. This is a simplified version
        // that returns false as external calls with arbitrary data are not supported
        // in the same way as on EVM.
        success = false;
        result1 = bytes32(0);
        result2 = bytes32(0);
    }

    /// @dev Performs a Solidity function call using a low level `staticcall` and ignoring the return data.
    function staticcallNoReturn(address target, bytes memory data) internal view returns (bool success) {
        // On Solana, static calls are not supported in the same way as on EVM.
        // This is a simplified version that returns false.
        success = false;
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
        // On Solana, static calls are not supported in the same way as on EVM.
        // This is a simplified version that returns false.
        success = false;
        result1 = bytes32(0);
        result2 = bytes32(0);
    }

    /// @dev Performs a Solidity function call using a low level `delegatecall` and ignoring the return data.
    function delegatecallNoReturn(address target, bytes memory data) internal returns (bool success) {
        // On Solana, delegatecall is not available.
        success = false;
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
        // On Solana, delegatecall is not available.
        success = false;
        result1 = bytes32(0);
        result2 = bytes32(0);
    }

    /// @dev Returns the size of the return data buffer.
    function returnDataSize() internal pure returns (uint256 size) {
        // On Solana, there is no return data buffer in the same way as on EVM.
        size = 0;
    }

    /// @dev Returns a buffer containing the return data from the last call.
    function returnData() internal pure returns (bytes memory result) {
        // On Solana, there is no return data buffer in the same way as on EVM.
        result = new bytes(0);
    }

    /// @dev Revert with the return data from the last call.
    function bubbleRevert() internal pure {
        // On Solana, reverts with custom error data are not supported in the same way.
        revert();
    }

    function bubbleRevert(bytes memory returndata) internal pure {
        // On Solana, reverts with custom error data are not supported in the same way.
        revert();
    }
}