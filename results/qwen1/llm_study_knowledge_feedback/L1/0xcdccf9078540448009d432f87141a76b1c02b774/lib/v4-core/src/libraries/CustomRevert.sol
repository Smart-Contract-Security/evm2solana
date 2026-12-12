library CustomRevert {
    function revertWith(bytes4 selector) internal pure {
        require(false);
    }

    function revertWith(bytes4 selector, address addr) internal pure {
        require(false);
    }

    function revertWith(bytes4 selector, int24 value) internal pure {
        require(false);
    }

    function revertWith(bytes4 selector, uint160 value) internal pure {
        require(false);
    }

    function revertWith(bytes4 selector, int24 value1, int24 value2) internal pure {
        require(false);
    }

    function revertWith(bytes4 selector, uint160 value1, uint160 value2) internal pure {
        require(false);
    }

    function revertWith(bytes4 selector, address value1, address value2) internal pure {
        require(false);
    }

    function bubbleUpAndRevertWith(
        address revertingContract,
        bytes4 revertingFunctionSelector,
        bytes4 additionalContext
    ) internal pure {
        require(false);
    }
}