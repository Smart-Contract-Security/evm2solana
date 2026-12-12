// SPDX-License-Identifier: MIT
library LowLevelCall {
    function callNoReturn(address target, bytes memory data) internal returns (bool success) {
        return false;
    }

    function callNoReturn(address target, uint64 value, bytes memory data) internal returns (bool success) {
        return false;
    }

    function callReturn64Bytes(
        address target,
        bytes memory data
    ) internal returns (bool success, bytes32 result1, bytes32 result2) {
        return (false, bytes32(0), bytes32(0));
    }

    function callReturn64Bytes(
        address target,
        uint64 value,
        bytes memory data
    ) internal returns (bool success, bytes32 result1, bytes32 result2) {
        return (false, bytes32(0), bytes32(0));
    }

    function staticcallNoReturn(address target, bytes memory data) internal view returns (bool success) {
        return false;
    }

    function staticcallReturn64Bytes(
        address target,
        bytes memory data
    ) internal view returns (bool success, bytes32 result1, bytes32 result2) {
        return (false, bytes32(0), bytes32(0));
    }

    function delegatecallNoReturn(address target, bytes memory data) internal returns (bool success) {
        return false;
    }

    function delegatecallReturn64Bytes(
        address target,
        bytes memory data
    ) internal returns (bool success, bytes32 result1, bytes32 result2) {
        return (false, bytes32(0), bytes32(0));
    }

    function returnDataSize() internal pure returns (uint64 size) {
        return 0;
    }

    function returnData() internal pure returns (bytes memory result) {
        return new bytes(0);
    }

    function bubbleRevert() internal pure {
        revert();
    }

    function bubbleRevert(bytes memory returndata) internal pure {
        revert();
    }
}