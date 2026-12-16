// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

library LowLevelCall {
    function callNoReturn(address target, bytes memory data) internal returns (bool success) {
        return callNoReturn(target, 0, data);
    }

    function callNoReturn(address target, uint256 value, bytes memory data) internal returns (bool success) {
        require(value == 0, "Solana CPI cannot transfer native value");
        (success, ) = target.call{accounts: tx.accounts}(data);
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
        require(value == 0, "Solana CPI cannot transfer native value");
        bytes memory ret;
        (success, ret) = target.call{accounts: tx.accounts}(data);
        if (ret.length >= 32) {
            for (uint256 i = 0; i < 32; i++) {
                result1 |= bytes32(uint256(uint8(ret[i]))) >> (i * 8);
            }
        }
        if (ret.length >= 64) {
            for (uint256 i = 0; i < 32; i++) {
                result2 |= bytes32(uint256(uint8(ret[32 + i]))) >> (i * 8);
            }
        }
    }

    function staticcallNoReturn(address target, bytes memory data) internal view returns (bool success) {
        (success, ) = target.call{accounts: tx.accounts}(data);
    }

    function staticcallReturn64Bytes(
        address target,
        bytes memory data
    ) internal view returns (bool success, bytes32 result1, bytes32 result2) {
        bytes memory ret;
        (success, ret) = target.call{accounts: tx.accounts}(data);
        if (ret.length >= 32) {
            for (uint256 i = 0; i < 32; i++) {
                result1 |= bytes32(uint256(uint8(ret[i]))) >> (i * 8);
            }
        }
        if (ret.length >= 64) {
            for (uint256 i = 0; i < 32; i++) {
                result2 |= bytes32(uint256(uint8(ret[32 + i]))) >> (i * 8);
            }
        }
    }

    function delegatecallNoReturn(address target, bytes memory data) internal returns (bool success) {
        (success, ) = target.call{accounts: tx.accounts}(data);
    }

    function delegatecallReturn64Bytes(
        address target,
        bytes memory data
    ) internal returns (bool success, bytes32 result1, bytes32 result2) {
        bytes memory ret;
        (success, ret) = target.call{accounts: tx.accounts}(data);
        if (ret.length >= 32) {
            for (uint256 i = 0; i < 32; i++) {
                result1 |= bytes32(uint256(uint8(ret[i]))) >> (i * 8);
            }
        }
        if (ret.length >= 64) {
            for (uint256 i = 0; i < 32; i++) {
                result2 |= bytes32(uint256(uint8(ret[32 + i]))) >> (i * 8);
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
        revert("LowLevelCall: no return data on Solana");
    }

    function bubbleRevert(bytes memory returndata) internal pure {
        if (returndata.length > 0) {
            string memory msg_;
            assembly {
                msg_ := add(returndata, 0x20)
            }
            revert(msg_);
        } else {
            revert("LowLevelCall: empty revert data");
        }
    }
}