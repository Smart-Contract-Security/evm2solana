// SPDX-License-Identifier: MIT
// OpenZeppelin Contracts (last updated v5.5.0) (utils/Address.sol)

pragma solidity ^0.8.20;

/**
 * @dev Collection of functions related to the address type
 */
library Address {
    function sendValue(address payable recipient, uint256 amount) internal {
        if (tx.accounts.this_program.lamports < amount) {
            revert("InsufficientBalance");
        }
        (bool success, ) = recipient.call{value: amount}("");
        if (!success) {
            revert("FailedCall");
        }
    }

    function functionCall(address target, bytes memory data) internal returns (bytes memory) {
        return functionCallWithValue(target, data, 0);
    }

    function functionCallWithValue(address target, bytes memory data, uint256 value) internal returns (bytes memory) {
        if (tx.accounts.this_program.lamports < value) {
            revert("InsufficientBalance");
        }
        (bool success, bytes memory returndata) = target.call{value: value}(data);
        if (success && returndata.length > 0) {
            return returndata;
        } else if (success) {
            revert("AddressEmptyCode");
        } else if (returndata.length > 0) {
            revert(string(returndata));
        } else {
            revert("FailedCall");
        }
    }

    function functionStaticCall(address target, bytes memory data) internal view returns (bytes memory) {
        (bool success, bytes memory returndata) = target.staticcall(data);
        if (success && returndata.length > 0) {
            return returndata;
        } else if (success) {
            revert("AddressEmptyCode");
        } else if (returndata.length > 0) {
            revert(string(returndata));
        } else {
            revert("FailedCall");
        }
    }

    function functionDelegateCall(address target, bytes memory data) internal returns (bytes memory) {
        (bool success, bytes memory returndata) = target.delegatecall(data);
        if (success && returndata.length > 0) {
            return returndata;
        } else if (success) {
            revert("AddressEmptyCode");
        } else if (returndata.length > 0) {
            revert(string(returndata));
        } else {
            revert("FailedCall");
        }
    }

    function verifyCallResultFromTarget(
        address target,
        bool success,
        bytes memory returndata
    ) internal view returns (bytes memory) {
        if (success && returndata.length > 0) {
            return returndata;
        } else if (success) {
            revert("AddressEmptyCode");
        } else if (returndata.length > 0) {
            revert(string(returndata));
        } else {
            revert("FailedCall");
        }
    }

    function verifyCallResult(bool success, bytes memory returndata) internal pure returns (bytes memory) {
        if (success) {
            return returndata;
        } else if (returndata.length > 0) {
            revert(string(returndata));
        } else {
            revert("FailedCall");
        }
    }
}