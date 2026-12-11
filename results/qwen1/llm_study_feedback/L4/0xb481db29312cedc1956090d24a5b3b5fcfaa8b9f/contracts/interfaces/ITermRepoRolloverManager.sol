//SPDX-License-Identifier: Unlicense
pragma solidity ^0.8.22;

struct TermRepoRolloverElection {
    bytes32 termRepoId;
    uint256 lockedAmount;
}

struct TermRepoRolloverElectionSubmission {
    bytes32 termRepoId;
    uint256 lockedAmount;
    uint8 v;
    bytes32 r;
    bytes32 s;
}

interface ITermController {
}

abstract contract ITermRepoRolloverManager {

    // ========================================================================
    // = State Variables  =====================================================
    // ========================================================================
    function termController() public view virtual returns (address);

    // ========================================================================
    // = APIs  ================================================================
    // ========================================================================

    /// @notice An external function that accepted Term Repo rollover instructions
    /// @param termRepoRolloverElectionSubmission A struct containing borrower rollover instructions
    function electRollover(
        TermRepoRolloverElectionSubmission
            calldata termRepoRolloverElectionSubmission
    ) external virtual;

    /// @notice Elect rollover on behalf of a borrower (DIAMOND_ROLE)
    /// @param borrower The address of the borrower for whom rollover is being elected
    /// @param termRepoRolloverElectionSubmission A struct containing borrower rollover instructions
    function electRollover(
        address borrower,
        TermRepoRolloverElectionSubmission
            calldata termRepoRolloverElectionSubmission
    ) external virtual;

    /// @notice A view function that returns borrower rollover instructions
    /// @param borrower The address of the borrower
    /// @return A struct containing borrower rollover instructions
    function getRolloverInstructions(
        address borrower
    ) external view virtual returns (TermRepoRolloverElection memory);

    /// @notice An external function to cancel previously submitted rollover instructions, if it hasn't been locked into an auction
    function cancelRollover() external virtual;

    /// @notice Cancel rollover on behalf of a borrower (DIAMOND_ROLE)
    /// @param borrower The address of the borrower for whom rollover is being cancelled
    function cancelRollover(address borrower) external virtual;

    
    // ========================================================================
    // = Fulfiller Functions ================================================
    // ========================================================================

    /// @notice An external function called by repo servicer to to mark rollover as fulfilled
    /// @param borrower The address of the borrower
    function fulfillRollover(address borrower) external virtual;
}