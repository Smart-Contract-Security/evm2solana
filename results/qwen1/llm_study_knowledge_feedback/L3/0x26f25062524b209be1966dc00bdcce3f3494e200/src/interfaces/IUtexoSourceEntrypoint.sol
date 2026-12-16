// SPDX-License-Identifier: MIT

/// @title IUtexoSourceEntrypoint
/// @notice User-facing deposit entrypoint on source chains.
interface IUtexoSourceEntrypoint {
    // =========================================================================
    // Types
    // =========================================================================

    struct DepositParams {
        uint64 amountLD;
        uint64 minAmountLD;
        bytes  extraOptions;
        bytes  payload;
    }

    // =========================================================================
    // Events
    // =========================================================================

    event Deposit(
        bytes32 guid,
        address user,
        uint64 amountLD,
        uint64 sourceChainId,
        uint64 destinationChainId,
        string destinationAddress,
        uint64 operationId,
        bytes settlementData
    );

    // =========================================================================
    // State views
    // =========================================================================

    function token() external view returns (address);
    function oft() external view returns (address);
    function dstEid() external view returns (uint32);
    function lzAdapter() external view returns (bytes32);

    // =========================================================================
    // User entry point
    // =========================================================================

    function deposit(DepositParams calldata p) external returns (bytes32 guid);

    function quote(DepositParams calldata p) external view returns (uint64 nativeFee);
}