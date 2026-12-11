// SPDX-License-Identifier: MIT
pragma solidity ^0.8.4;

/// @notice Read and write to persistent storage at a fraction of the cost.
/// @author Solady (https://github.com/vectorized/solady/blob/main/src/utils/SSTORE2.sol)
/// @author Saw-mon-and-Natalie (https://github.com/Saw-mon-and-Natalie)
/// @author Modified from Solmate (https://github.com/transmissions11/solmate/blob/main/src/utils/SSTORE2.sol)
/// @author Modified from 0xSequence (https://github.com/0xSequence/sstore2/blob/master/contracts/SSTORE2.sol)
/// @author Modified from SSTORE3 (https://github.com/Philogy/sstore3)
/// @dev Ported for Solana via Solang. EVM-specific opcodes (CREATE, CREATE2, EXTCODECOPY, etc.)
/// are not available on Solana. Data is stored in contract account data instead.
library SSTORE2 {
    uint256 private constant _CREATE3_PROXY_INITCODE = 0x67363d3d37363d34f03d5260086018f3;

    bytes32 internal constant CREATE3_PROXY_INITCODE_HASH =
        0x21c35dbe1b344a2488cf3321d6ce542f8e9f305544ff09e4993a62319a497c1f;

    error DeploymentFailed();

    struct Storage {
        mapping(address => bytes) data;
        uint256 counter;
    }

    function write(Storage storage s, bytes memory data) internal returns (address pointer) {
        s.counter++;
        pointer = address(uint160(s.counter));
        s.data[pointer] = data;
    }

    function writeCounterfactual(Storage storage s, bytes memory data, bytes32 salt)
        internal
        returns (address pointer)
    {
        pointer = address(uint160(uint256(keccak256(abi.encodePacked(salt, data)))));
        s.data[pointer] = data;
    }

    function writeDeterministic(Storage storage s, bytes memory data, bytes32 salt)
        internal
        returns (address pointer)
    {
        pointer = address(uint160(uint256(keccak256(abi.encodePacked(salt)))));
        s.data[pointer] = data;
    }

    function initCodeHash(bytes memory data) internal pure returns (bytes32 hash) {
        hash = keccak256(data);
    }

    function predictCounterfactualAddress(bytes memory data, bytes32 salt)
        internal
        view
        returns (address pointer)
    {
        pointer = predictCounterfactualAddress(data, salt, address(this));
    }

    function predictCounterfactualAddress(bytes memory data, bytes32 salt, address deployer)
        internal
        pure
        returns (address predicted)
    {
        predicted = address(uint160(uint256(keccak256(abi.encodePacked(deployer, salt, data)))));
    }

    function predictDeterministicAddress(bytes32 salt) internal view returns (address pointer) {
        pointer = predictDeterministicAddress(salt, address(this));
    }

    function predictDeterministicAddress(bytes32 salt, address deployer)
        internal
        pure
        returns (address pointer)
    {
        pointer = address(uint160(uint256(keccak256(abi.encodePacked(deployer, salt)))));
    }

    function read(Storage storage s, address pointer) internal view returns (bytes memory data) {
        data = s.data[pointer];
    }

    function read(Storage storage s, address pointer, uint256 start) internal view returns (bytes memory data) {
        bytes memory stored = s.data[pointer];
        if (start >= stored.length) {
            return new bytes(0);
        }
        uint256 len = stored.length - start;
        data = new bytes(len);
        for (uint256 i = 0; i < len; i++) {
            data[i] = stored[start + i];
        }
    }

    function read(Storage storage s, address pointer, uint256 start, uint256 end)
        internal
        view
        returns (bytes memory data)
    {
        bytes memory stored = s.data[pointer];
        if (start >= stored.length || start >= end) {
            return new bytes(0);
        }
        if (end > stored.length) {
            end = stored.length;
        }
        uint256 len = end - start;
        data = new bytes(len);
        for (uint256 i = 0; i < len; i++) {
            data[i] = stored[start + i];
        }
    }
}