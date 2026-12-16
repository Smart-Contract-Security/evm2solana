// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

library LowLevelCall {
    function callNoReturn(address target, bytes memory data) internal returns (bool success) {
        return callNoReturn(target, 0, data);
    }

    function callNoReturn(address target, uint256 value, bytes memory data) internal returns (bool success) {
        if (value > 0) {
            AccountInfo ai = tx.accounts[target];
            AccountInfo sender = tx.accounts[msg.sender];
            sender.lamports -= value;
            ai.lamports += value;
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
            AccountInfo ai = tx.accounts[target];
            AccountInfo sender = tx.accounts[msg.sender];
            sender.lamports -= value;
            ai.lamports += value;
        }
        bytes memory ret;
        (success, ret) = target.call(data);
        if (ret.length >= 32) {
            bytes32 temp;
            for (uint i = 0; i < 32; i++) {
                temp |= bytes32(uint256(uint8(ret[i]))) >> (i * 8);
            }
            result1 = temp;
        }
        if (ret.length >= 64) {
            bytes32 temp;
            for (uint i = 0; i < 32; i++) {
                temp |= bytes32(uint256(uint8(ret[32 + i]))) >> (i * 8);
            }
            result2 = temp;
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
            bytes32 temp;
            for (uint i = 0; i < 32; i++) {
                temp |= bytes32(uint256(uint8(ret[i]))) >> (i * 8);
            }
            result1 = temp;
        }
        if (ret.length >= 64) {
            bytes32 temp;
            for (uint i = 0; i < 32; i++) {
                temp |= bytes32(uint256(uint8(ret[32 + i]))) >> (i * 8);
            }
            result2 = temp;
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
            bytes32 temp;
            for (uint i = 0; i < 32; i++) {
                temp |= bytes32(uint256(uint8(ret[i]))) >> (i * 8);
            }
            result1 = temp;
        }
        if (ret.length >= 64) {
            bytes32 temp;
            for (uint i = 0; i < 32; i++) {
                temp |= bytes32(uint256(uint8(ret[32 + i]))) >> (i * 8);
            }
            result2 = temp;
        }
    }

    function returnDataSize() internal pure returns (uint256 size) {
        size = 0;
    }

    function returnData() internal pure returns (bytes memory result) {
        result = new bytes(0);
    }

    function bubbleRevert() internal pure {
        revert();
    }

    function bubbleRevert(bytes memory returndata) internal pure {
        revert();
    }
}