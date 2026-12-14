// SPDX-License-Identifier: MIT

interface ITransferHook {
    /// @notice Runs validation before a transfer executes.
    /// @param from address The address sending tokens.
    function beforeTransfer(address from) external view;
}