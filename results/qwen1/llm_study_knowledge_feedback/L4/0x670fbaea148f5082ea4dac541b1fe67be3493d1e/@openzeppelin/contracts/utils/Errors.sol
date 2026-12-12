contract Errors {
    uint64 insufficientBalanceCode = 1;
    uint64 failedCallCode = 2;
    uint64 failedDeploymentCode = 3;
    uint64 missingPrecompileCode = 4;

    function InsufficientBalance(uint64 balance, uint64 needed) public view {
        revert();
    }

    function FailedCall() public view {
        revert();
    }

    function FailedDeployment() public view {
        revert();
    }

    function MissingPrecompile(address addr) public view {
        revert();
    }
}