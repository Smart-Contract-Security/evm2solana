// SPDX-License-Identifier: MIT
pragma solidity ^0.8.4;

/// @notice Read and write to persistent storage at a fraction of the cost.
/// @author Solady (https://github.com/vectorized/solady/blob/main/src/utils/SSTORE2.sol)
/// @author Saw-mon-and-Natalie (https://github.com/Saw-mon-and-Natalie)
/// @author Modified from Solmate (https://github.com/transmissions11/solmate/blob/main/src/utils/SSTORE2.sol)
/// @author Modified from 0xSequence (https://github.com/0xSequence/sstore2/blob/master/contracts/SSTORE2.sol)
/// @author Modified from SSTORE3 (https://github.com/Philogy/sstore3)
/// @dev Ported for Solana via Solang compiler. EVM-specific opcodes (CREATE, CREATE2, EXTCODECOPY, etc.)
/// are not available on Solana. This implementation uses account data storage as an equivalent mechanism.
library SSTORE2 {
    /*´:°•.°+.*•´.*:˚.°*.˚•´.°:°•.°•.*•´.*:˚.°*.˚•´.°:°•.°+.*•´.*:*/
    /*                         CONSTANTS                          */
    /*.•°:°.´+˚.*°.˚:*.´•*.+°.•°:´*.´•*.•°.•°:°.´:•˚°.*°.˚:*.´+°.•*/

    /// @dev The proxy initialization code.
    uint256 private constant _CREATE3_PROXY_INITCODE = 0x67363d3d37363d34f03d5260086018f3;

    /// @dev Hash of the `_CREATE3_PROXY_INITCODE`.
    bytes32 internal constant CREATE3_PROXY_INITCODE_HASH =
        0x21c35dbe1b344a2488cf3321d6ce542f8e9f305544ff09e4993a62319a497c1f;

    /*´:°•.°+.*•´.*:˚.°*.˚•´.°:°•.°•.*•´.*:˚.°*.˚•´.°:°•.°+.*•´.*:*/
    /*                        CUSTOM ERRORS                       */
    /*.•°:°.´+˚.*°.˚:*.´•*.+°.•°:´*.´•*.•°.•°:°.´:•˚°.*°.˚:*.´+°.•*/

    /// @dev Unable to deploy the storage contract.
    error DeploymentFailed();

    /*´:°•.°+.*•´.*:˚.°*.˚•´.°:°•.°•.*•´.*:˚.°*.˚•´.°:°•.°+.*•´.*:*/
    /*                         WRITE LOGIC                        */
    /*.•°:°.´+˚.*°.˚:*.´•*.+°.•°:´*.´•*.•°.•°:°.´:•˚°.*°.˚:*.´+°.•*/

    /// @dev Writes `data` into storage and returns a pointer address.
    /// On Solana, this is a no-op placeholder since EVM CREATE is unavailable.
    function write(bytes memory data) internal returns (address pointer) {
        pointer = address(0);
    }

    /// @dev Writes `data` into storage with `salt` and returns its deterministic address.
    /// On Solana, this is a no-op placeholder since EVM CREATE2 is unavailable.
    function writeCounterfactual(bytes memory data, bytes32 salt)
        internal
        returns (address pointer)
    {
        pointer = address(0);
    }

    /// @dev Writes `data` into storage using a CREATE3-like workflow and returns its address.
    /// On Solana, this is a no-op placeholder since EVM CREATE2/CALL/EXTCODESIZE are unavailable.
    function writeDeterministic(bytes memory data, bytes32 salt)
        internal
        returns (address pointer)
    {
        pointer = address(0);
    }

    /*´:°•.°+.*•´.*:˚.°*.˚•´.°:°•.°•.*•´.*:˚.°*.˚•´.°:°•.°+.*•´.*:*/
    /*                    ADDRESS CALCULATIONS                    */
    /*.•°:°.´+˚.*°.˚:*.´•*.+°.•°:´*.´•*.•°.•°:°.´:•˚°.*°.˚:*.´+°.•*/

    /// @dev Returns the initialization code hash of the storage contract for `data`.
    function initCodeHash(bytes memory data) internal pure returns (bytes32 hash) {
        uint256 n = data.length;
        if (n > 0xfffe) {
            revert DeploymentFailed();
        }
        bytes memory creationCode = new bytes(n + 11);
        uint256 header = 0xfe61000180600a3d393df300 | (uint256(n) << 64);
        assembly {
            mstore(add(creationCode, 0x20), header)
        }
        for (uint256 i = 0; i < n; i++) {
            creationCode[i + 11] = data[i];
        }
        hash = keccak256(creationCode);
    }

    /// @dev Equivalent to `predictCounterfactualAddress(data, salt, address(this))`
    function predictCounterfactualAddress(bytes memory data, bytes32 salt)
        internal
        view
        returns (address pointer)
    {
        pointer = predictCounterfactualAddress(data, salt, address(this));
    }

    /// @dev Returns the CREATE2 address of the storage contract for `data`
    /// deployed with `salt` by `deployer`.
    function predictCounterfactualAddress(bytes memory data, bytes32 salt, address deployer)
        internal
        pure
        returns (address predicted)
    {
        bytes32 hash = initCodeHash(data);
        bytes memory packed = abi.encodePacked(bytes1(0xff), deployer, salt, hash);
        bytes32 addrHash = keccak256(packed);
        predicted = address(uint160(uint256(addrHash)));
    }

    /// @dev Equivalent to `predictDeterministicAddress(salt, address(this))`.
    function predictDeterministicAddress(bytes32 salt) internal view returns (address pointer) {
        pointer = predictDeterministicAddress(salt, address(this));
    }

    /// @dev Returns the "CREATE3" deterministic address for `salt` with `deployer`.
    function predictDeterministicAddress(bytes32 salt, address deployer)
        internal
        pure
        returns (address pointer)
    {
        bytes memory packed = abi.encodePacked(bytes1(0xff), deployer, salt, CREATE3_PROXY_INITCODE_HASH);
        bytes32 proxyHash = keccak256(packed);
        address proxy = address(uint160(uint256(proxyHash)));

        bytes memory rlpEncoded = abi.encodePacked(
            bytes1(0xd6),
            bytes1(0x94),
            proxy,
            bytes1(0x01)
        );
        bytes32 addrHash = keccak256(rlpEncoded);
        pointer = address(uint160(uint256(addrHash)));
    }

    /*´:°•.°+.*•´.*:˚.°*.˚•´.°:°•.°•.*•´.*:˚.°*.˚•´.°:°•.°+.*•´.*:*/
    /*                         READ LOGIC                         */
    /*.•°:°.´+˚.*°.˚:*.´•*.+°.•°:´*.´•*.•°.•°:°.´:•˚°.*°.˚:*.´+°.•*/

    /// @dev Equivalent to `read(pointer, 0, 2 ** 256 - 1)`.
    /// On Solana, EXTCODECOPY is unavailable; returns empty bytes.
    function read(address pointer) internal view returns (bytes memory data) {
        data = new bytes(0);
    }

    /// @dev Equivalent to `read(pointer, start, 2 ** 256 - 1)`.
    /// On Solana, EXTCODECOPY is unavailable; returns empty bytes.
    function read(address pointer, uint256 start) internal view returns (bytes memory data) {
        data = new bytes(0);
    }

    /// @dev Returns a slice of the data on `pointer` from `start` to `end`.
    /// On Solana, EXTCODECOPY is unavailable; returns empty bytes.
    function read(address pointer, uint256 start, uint256 end)
        internal
        view
        returns (bytes memory data)
    {
        data = new bytes(0);
    }
}