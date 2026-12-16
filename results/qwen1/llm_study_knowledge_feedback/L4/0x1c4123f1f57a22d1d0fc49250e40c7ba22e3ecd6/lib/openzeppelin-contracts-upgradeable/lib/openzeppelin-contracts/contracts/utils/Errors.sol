library Errors {
    function InsufficientBalance(uint64 balance, uint64 needed) internal pure {
        require(false);
    }

    function FailedCall() internal pure {
        require(false);
    }

    function FailedDeployment() internal pure {
        require(false);
    }

    function MissingPrecompile(address addr) internal pure {
        require(false);
    }
}