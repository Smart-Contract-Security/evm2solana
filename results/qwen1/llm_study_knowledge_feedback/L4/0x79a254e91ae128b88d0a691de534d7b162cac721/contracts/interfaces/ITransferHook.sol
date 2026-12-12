/// @title  ITransferHook
/// @notice Interface for pre-transfer validation hooks.
/// @dev    Implementations should revert when a transfer should be blocked.
@program_id("11111111111111111111111111111111")
interface ITransferHook {
    /// @notice Runs validation before a transfer executes.
    /// @param from address The address sending tokens.
    function beforeTransfer(address from) external view;
}