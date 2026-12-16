// SPDX-License-Identifier: MIT
// OpenZeppelin Contracts (last updated v5.1.0) (utils/Errors.sol)

/**
 * @dev Collection of common custom errors used in multiple contracts
 *
 * IMPORTANT: Backwards compatibility is not guaranteed in future versions of the library.
 * It is recommended to avoid relying on the error API for critical functionality.
 *
 * _Available since v5.1._
 */
library Errors {
    /**
     * @dev The ETH balance of the account is not enough to perform the operation.
     */
    function InsufficientBalance(uint64 balance, uint64 needed) internal pure {
        require(false);
    }

    /**
     * @dev A call to an address target failed. The target may have reverted.
     */
    function FailedCall() internal pure {
        require(false);
    }

    /**
     * @dev The deployment failed.
     */
    function FailedDeployment() internal pure {
        require(false);
    }

    /**
     * @dev A necessary precompile is missing.
     */
    function MissingPrecompile(address addr) internal pure {
        require(false);
    }
}