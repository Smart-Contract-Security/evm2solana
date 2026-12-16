// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

library CustomRevert {
    error WrappedError(address target, bytes4 selector, bytes reason, bytes details);

    function revertWith(bytes4 selector) internal pure {
        revert(abi.encodePacked(selector));
    }

    function revertWith(bytes4 selector, address addr) internal pure {
        revert(abi.encodePacked(selector, addr));
    }

    function revertWith(bytes4 selector, int24 value) internal pure {
        revert(abi.encodePacked(selector, value));
    }

    function revertWith(bytes4 selector, uint160 value) internal pure {
        revert(abi.encodePacked(selector, value));
    }

    function revertWith(bytes4 selector, int24 value1, int24 value2) internal pure {
        revert(abi.encodePacked(selector, value1, value2));
    }

    function revertWith(bytes4 selector, uint160 value1, uint160 value2) internal pure {
        revert(abi.encodePacked(selector, value1, value2));
    }

    function revertWith(bytes4 selector, address value1, address value2) internal pure {
        revert(abi.encodePacked(selector, value1, value2));
    }

    function bubbleUpAndRevertWith(
        address revertingContract,
        bytes4 revertingFunctionSelector,
        bytes4 additionalContext
    ) internal pure {
        bytes memory reason = new bytes(0);
        bytes memory details = abi.encodePacked(additionalContext);
        revert WrappedError(revertingContract, revertingFunctionSelector, reason, details);
    }
}