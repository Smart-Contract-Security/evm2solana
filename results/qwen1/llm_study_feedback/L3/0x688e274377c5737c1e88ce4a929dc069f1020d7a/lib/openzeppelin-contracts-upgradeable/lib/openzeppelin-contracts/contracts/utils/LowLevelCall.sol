// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

library LowLevelCall {
    function callNoReturn(address target, bytes memory data) internal returns (bool success) {
        return callNoReturn(target, 0, data);
    }

    function callNoReturn(address target, uint256 value, bytes memory data) internal returns (bool success) {
        if (value > 0) {
            payable(target).transfer(value);
        }
        (success, ) = target.call(data);
    }

    function callReturn64Bytes(
        address target,
        bytes memory data
    ) internal returns (bool success, bytes32 result1, bytes32 result2) {
        return callReturn64Bytes(target, 0, data);
    }

    function callReturn64Bytes(
        address target,
        uint256 value,
        bytes memory data
    ) internal returns (bool success, bytes32 result1, bytes32 result2) {
        if (value > 0) {
            payable(target).transfer(value);
        }
        bytes memory ret;
        (success, ret) = target.call(data);
        if (ret.length >= 32) {
            bytes32 r1;
            assembly {
                r1 := mload(add(ret, 32))
            }
            result1 = r1;
        }
        if (ret.length >= 64) {
            bytes32 r2;
            assembly {
                r2 := mload(add(ret, 64))
            }
            result2 = r2;
        }
    }

    function staticcallNoReturn(address target, bytes memory data) internal view returns (bool success) {
        (success, ) = target.call(data);
    }

    function staticcallReturn64Bytes(
        address target,
        bytes memory data
    ) internal view returns (bool success, bytes32 result1, bytes32 result2) {
        bytes memory ret;
        (success, ret) = target.call(data);
        if (ret.length >= 32) {
            bytes32 r1;
            assembly {
                r1 := mload(add(ret, 32))
            }
            result1 = r1;
        }
        if (ret.length >= 64) {
            bytes32 r2;
            assembly {
                r2 := mload(add(ret, 64))
            }
            result2 = r2;
        }
    }

    function delegatecallNoReturn(address target, bytes memory data) internal returns (bool success) {
        (success, ) = target.call(data);
    }

    function delegatecallReturn64Bytes(
        address target,
        bytes memory data
    ) internal returns (bool success, bytes32 result1, bytes32 result2) {
        bytes memory ret;
        (success, ret) = target.call(data);
        if (ret.length >= 32) {
            bytes32 r1;
            assembly {
                r1 := mload(add(ret, 32))
            }
            result1 = r1;
        }
        if (ret.length >= 64) {
            bytes32 r2;
            assembly {
                r2 := mload(add(ret, 64))
            }
            result2 = r2;
        }
    }

    function returnDataSize() internal pure returns (uint256 size) {
        size = 0;
    }

    function returnData() internal pure returns (bytes memory result) {
        result = new bytes(0);
    }

    function bubbleRevert() internal pure {
        revert("LowLevelCall: no return data on Solana");
    }

    function bubbleRevert(bytes memory returndata) internal pure {
        require(false, string(returndata));
    }
}