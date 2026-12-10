//SPDX-License-Identifier: Unlicense
pragma solidity ^0.8.22;

struct TermRepoRolloverElection {
    bool elected;
}

struct TermRepoRolloverElectionSubmission {
    bool elected;
}

interface ITermController {
}

@program_id("TermRepoRolloverManager11111111111111111111111")
interface ITermRepoRolloverManager {

    // ========================================================================
    // = State Variables  =====================================================
    // ========================================================================
    @selector([0x01, 0x00, 0x00, 0x00])
    function termController() external view returns (ITermController);

    // ========================================================================
    // = APIs  ================================================================
    // ========================================================================

    /// @notice An external function that accepted Term Repo rollover instructions
    /// @param termRepoRolloverElectionSubmission A struct containing borrower rollover instructions
    @selector([0x02, 0x00, 0x00, 0x00])
    function electRollover(
        TermRepoRolloverElectionSubmission
            calldata termRepoRolloverElectionSubmission
    ) external;

    /// @notice Elect rollover on behalf of a borrower (DIAMOND_ROLE)
    /// @param borrower The address of the borrower for whom rollover is being elected
    /// @param termRepoRolloverElectionSubmission A struct containing borrower rollover instructions
    @selector([0x03, 0x00, 0x00, 0x00])
    function electRollover(
        address borrower,
        TermRepoRolloverElectionSubmission
            calldata termRepoRolloverElectionSubmission
    ) external;

    /// @notice A view function that returns borrower rollover instructions
    /// @param borrower The address of the borrower
    /// @return A struct containing borrower rollover instructions
    @selector([0x04, 0x00, 0x00, 0x00])
    function getRolloverInstructions(
        address borrower
    ) external view returns (TermRepoRolloverElection memory);

    /// @notice An external function to cancel previously submitted rollover instructions, if it hasn't been locked into an auction
    @selector([0x05, 0x00, 0x00, 0x00])
    function cancelRollover() external;

    /// @notice Cancel rollover on behalf of a borrower (DIAMOND_ROLE)
    /// @param borrower The address of the borrower for whom rollover is being cancelled
    @selector([0x06, 0x00, 0x00, 0x00])
    function cancelRollover(address borrower) external;

    
    // ========================================================================
    // = Fulfiller Functions ================================================
    // ========================================================================

    /// @notice An external function called by repo servicer to to mark rollover as fulfilled
    /// @param borrower The address of the borrower
    @selector([0x07, 0x00, 0x00, 0x00])
    function fulfillRollover(address borrower) external;
}