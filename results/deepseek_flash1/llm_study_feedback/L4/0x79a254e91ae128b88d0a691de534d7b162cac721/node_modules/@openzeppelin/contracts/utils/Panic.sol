// SPDX-License-Identifier: MIT
// OpenZeppelin Contracts (last updated v5.1.0) (utils/Panic.sol)

pragma solidity ^0.8.20;

/**
 * @dev Helper library for emitting standardized panic codes.
 *
 * ```solidity
 * contract Example {
 *      using Panic for uint256;
 *
 *      // Use any of the declared internal constants
 *      function foo() { Panic.GENERIC.panic(); }
 *
 *      // Alternatively
 *      function foo() { Panic.panic(Panic.GENERIC); }
 * }
 * ```
 *
 * Follows the list from https://github.com/ethereum/solidity/blob/v0.8.24/libsolutil/ErrorCodes.h[libsolutil].
 *
 * _Available since v5.1._
 */
// slither-disable-next-line unused-state
library Panic {
    /// @dev generic / unspecified error
    uint256 internal constant GENERIC = 0x00;
    /// @dev used by the assert() builtin
    uint256 internal constant ASSERT = 0x01;
    /// @dev arithmetic underflow or overflow
    uint256 internal constant UNDER_OVERFLOW = 0x11;
    /// @dev division or modulo by zero
    uint256 internal constant DIVISION_BY_ZERO = 0x12;
    /// @dev enum conversion error
    uint256 internal constant ENUM_CONVERSION_ERROR = 0x21;
    /// @dev invalid encoding in storage
    uint256 internal constant STORAGE_ENCODING_ERROR = 0x22;
    /// @dev empty array pop
    uint256 internal constant EMPTY_ARRAY_POP = 0x31;
    /// @dev array out of bounds access
    uint256 internal constant ARRAY_OUT_OF_BOUNDS = 0x32;
    /// @dev resource error (too large allocation or too large array)
    uint256 internal constant RESOURCE_ERROR = 0x41;
    /// @dev calling invalid internal function
    uint256 internal constant INVALID_INTERNAL_FUNCTION = 0x51;

    /// @dev Reverts with a panic code. Recommended to use with
    /// the internal constants with predefined codes.
    function panic(uint256 code) internal pure {
        // Solana target: use revert with a custom error message containing the panic code
        // This simulates the EVM panic behavior by reverting with a descriptive message
        if (code == GENERIC) {
            revert("Panic: generic error");
        } else if (code == ASSERT) {
            revert("Panic: assertion failed");
        } else if (code == UNDER_OVERFLOW) {
            revert("Panic: arithmetic underflow or overflow");
        } else if (code == DIVISION_BY_ZERO) {
            revert("Panic: division or modulo by zero");
        } else if (code == ENUM_CONVERSION_ERROR) {
            revert("Panic: enum conversion error");
        } else if (code == STORAGE_ENCODING_ERROR) {
            revert("Panic: invalid encoding in storage");
        } else if (code == EMPTY_ARRAY_POP) {
            revert("Panic: empty array pop");
        } else if (code == ARRAY_OUT_OF_BOUNDS) {
            revert("Panic: array out of bounds access");
        } else if (code == RESOURCE_ERROR) {
            revert("Panic: resource error");
        } else if (code == INVALID_INTERNAL_FUNCTION) {
            revert("Panic: calling invalid internal function");
        } else {
            revert("Panic: unknown error");
        }
    }
}