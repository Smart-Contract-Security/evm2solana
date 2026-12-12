// SPDX-License-Identifier: MIT
// OpenZeppelin Contracts (last updated v5.1.0) (utils/Errors.sol)

library Errors {
    function InsufficientBalance(uint64 balance, uint64 needed) internal pure {
        revert("InsufficientBalance");
    }

    function FailedCall() internal pure {
        revert("FailedCall");
    }

    function FailedDeployment() internal pure {
        revert("FailedDeployment");
    }

    function MissingPrecompile(address addr) internal pure {
        revert("MissingPrecompile");
    }
}