contract Errors {
    function insufficientBalance(uint64 balance, uint64 needed) public pure {
        revert();
    }

    function failedCall() public pure {
        revert();
    }

    function failedDeployment() public pure {
        revert();
    }

    function missingPrecompile(address addr) public pure {
        revert();
    }
}