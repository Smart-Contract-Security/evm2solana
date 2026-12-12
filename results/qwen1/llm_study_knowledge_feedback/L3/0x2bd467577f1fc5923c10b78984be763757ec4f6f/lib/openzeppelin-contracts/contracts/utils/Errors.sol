library Errors {
    function InsufficientBalance(uint64 balance, uint64 needed) internal pure {
        revert();
    }

    function FailedCall() internal pure {
        revert();
    }

    function FailedDeployment() internal pure {
        revert();
    }

    function MissingPrecompile(address addr) internal pure {
        revert();
    }
}