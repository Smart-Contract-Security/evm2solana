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
        if (success && ret.length >= 64) {
            bytes32 r1;
            bytes32 r2;
            for (uint256 i = 0; i < 32; i++) {
                r1 |= bytes32(ret[i]) >> (i * 8);
                r2 |= bytes32(ret[32 + i]) >> (i * 8);
            }
            assembly {
                result1 := r1
                result2 := r2
            }
            // Use direct byte extraction instead of mload
            assembly {
                let p := add(ret, 0x20)
                result1 := mload(p)
                result2 := mload(add(p, 0x20))
            }
        }
        // Solana-compatible version without mload
        if (success && ret.length >= 64) {
            bytes32 temp1;
            bytes32 temp2;
            for (uint256 i = 0; i < 32; i++) {
                temp1 = temp1 | bytes32(uint256(uint8(ret[i])) << (248 - i * 8));
                temp2 = temp2 | bytes32(uint256(uint8(ret[32 + i])) << (248 - i * 8));
            }
            result1 = temp1;
            result2 = temp2;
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
        if (success && ret.length >= 64) {
            bytes32 temp1;
            bytes32 temp2;
            for (uint256 i = 0; i < 32; i++) {
                temp1 = temp1 | bytes32(uint256(uint8(ret[i])) << (248 - i * 8));
                temp2 = temp2 | bytes32(uint256(uint8(ret[32 + i])) << (248 - i * 8));
            }
            result1 = temp1;
            result2 = temp2;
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
        if (success && ret.length >= 64) {
            bytes32 temp1;
            bytes32 temp2;
            for (uint256 i = 0; i < 32; i++) {
                temp1 = temp1 | bytes32(uint256(uint8(ret[i])) << (248 - i * 8));
                temp2 = temp2 | bytes32(uint256(uint8(ret[32 + i])) << (248 - i * 8));
            }
            result1 = temp1;
            result2 = temp2;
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
        string memory errMsg;
        if (returndata.length > 0) {
            bytes memory strBytes = new bytes(returndata.length);
            for (uint256 i = 0; i < returndata.length; i++) {
                strBytes[i] = returndata[i];
            }
            errMsg = string(strBytes);
        } else {
            errMsg = "LowLevelCall: reverted";
        }
        revert(errMsg);
    }
}