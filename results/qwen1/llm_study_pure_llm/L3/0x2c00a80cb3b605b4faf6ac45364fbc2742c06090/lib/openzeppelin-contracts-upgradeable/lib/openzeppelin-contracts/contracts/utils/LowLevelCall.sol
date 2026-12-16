// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

library LowLevelCall {
    function callNoReturn(address target, bytes memory data) internal returns (bool success) {
        return callNoReturn(target, 0, data);
    }

    function callNoReturn(address target, uint256 value, bytes memory data) internal returns (bool success) {
        (success, ) = target.call{value: value}(data);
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
        bytes memory ret;
        (success, ret) = target.call{value: value}(data);
        if (ret.length >= 32) {
            assembly {
                result1 := mload(add(ret, 0x20))
            }
        }
        if (ret.length >= 64) {
            assembly {
                result2 := mload(add(ret, 0x40))
            }
        }
    }

    function staticcallNoReturn(address target, bytes memory data) internal view returns (bool success) {
        (success, ) = target.staticcall(data);
    }

    function staticcallReturn64Bytes(
        address target,
        bytes memory data
    ) internal view returns (bool success, bytes32 result1, bytes32 result2) {
        bytes memory ret;
        (success, ret) = target.staticcall(data);
        if (ret.length >= 32) {
            assembly {
                result1 := mload(add(ret, 0x20))
            }
        }
        if (ret.length >= 64) {
            assembly {
                result2 := mload(add(ret, 0x40))
            }
        }
    }

    function delegatecallNoReturn(address target, bytes memory data) internal returns (bool success) {
        (success, ) = target.delegatecall(data);
    }

    function delegatecallReturn64Bytes(
        address target,
        bytes memory data
    ) internal returns (bool success, bytes32 result1, bytes32 result2) {
        bytes memory ret;
        (success, ret) = target.delegatecall(data);
        if (ret.length >= 32) {
            assembly {
                result1 := mload(add(ret, 0x20))
            }
        }
        if (ret.length >= 64) {
            assembly {
                result2 := mload(add(ret, 0x40))
            }
        }
    }

    function returnDataSize() internal pure returns (uint256 size) {
        size = 0;
    }

    function returnData() internal pure returns (bytes memory result) {
        result = new bytes(0);
    }

    function bubbleRevert() internal pure {
        revert("LowLevelCall: bubbleRevert not supported on Solana");
    }

    function bubbleRevert(bytes memory returndata) internal pure {
        if (returndata.length > 0) {
            string memory msg_;
            assembly {
                msg_ := add(returndata, 0x20)
            }
            revert(msg_);
        } else {
            revert("LowLevelCall: reverted");
        }
    }
}