// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

import {PoolKey} from "./PoolKey.sol";

type PoolId is bytes32;

/// @notice Library for computing the ID of a pool
library PoolIdLibrary {
    /// @notice Returns value equal to keccak256(abi.encode(poolKey))
    function toId(PoolKey memory poolKey) internal pure returns (PoolId poolId) {
        bytes32[5] memory encoded;
        encoded[0] = bytes32(uint256(uint160(poolKey.token0)));
        encoded[1] = bytes32(uint256(uint160(poolKey.token1)));
        encoded[2] = bytes32(uint256(poolKey.fee));
        encoded[3] = bytes32(uint256(poolKey.tickSpacing));
        encoded[4] = bytes32(uint256(uint160(poolKey.hooks)));
        poolId = PoolId.wrap(keccak256(abi.encodePacked(encoded)));
    }
}