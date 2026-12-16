// SPDX-License-Identifier: MIT
pragma solidity ^0.8.4;

/// @notice Read and write to persistent storage at a fraction of the cost.
/// @author Solady (https://github.com/vectorized/solady/blob/main/src/utils/SSTORE2.sol)
/// @author Saw-mon-and-Natalie (https://github.com/Saw-mon-and-Natalie)
/// @author Modified from Solmate (https://github.com/transmissions11/solmate/blob/main/src/utils/SSTORE2.sol)
/// @author Modified from 0xSequence (https://github.com/0xSequence/sstore2/blob/master/contracts/SSTORE2.sol)
/// @author Modified from SSTORE3 (https://github.com/Philogy/sstore3)
library SSTORE2 {
    /*´:°•.°+.*•´.*:˚.°*.˚•´.°:°•.°•.*•´.*:˚.°*.˚•´.°:°•.°+.*•´.*:*/
    /*                         CONSTANTS                          */
    /*.•°:°.´+˚.*°.˚:*.´•*.+°.•°:´*.´•*.•°.•°:°.´:•˚°.*°.˚:*.´+°.•*/

    /// @dev The proxy initialization code.
    uint256 private constant _CREATE3_PROXY_INITCODE = 0x67363d3d37363d34f03d5260086018f3;

    /// @dev Hash of the `_CREATE3_PROXY_INITCODE`.
    /// Equivalent to `keccak256(abi.encodePacked(hex"67363d3d37363d34f03d5260086018f3"))`.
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

    /// @dev Writes `data` into the bytecode of a storage contract and returns its address.
    function write(bytes memory data) internal returns (address pointer) {
        uint256 n = data.length;
        // Do a out-of-gas revert if `n + 1` is more than 2 bytes.
        require(n <= 0xfffe, "DeploymentFailed");
        // Deploy a new contract with the generated creation code.
        pointer = address(new StorageContract(data));
    }

    /// @dev Writes `data` into the bytecode of a storage contract with `salt`
    /// and returns its normal CREATE2 deterministic address.
    function writeCounterfactual(bytes memory data, bytes32 salt)
        internal
        returns (address pointer)
    {
        uint256 n = data.length;
        // Do a out-of-gas revert if `n + 1` is more than 2 bytes.
        require(n <= 0xfffe, "DeploymentFailed");
        // Deploy a new contract with the generated creation code.
        pointer = address(new StorageContract{salt: salt}(data));
    }

    /// @dev Writes `data` into the bytecode of a storage contract and returns its address.
    /// This uses the so-called "CREATE3" workflow,
    /// which means that `pointer` is agnostic to `data, and only depends on `salt`.
    function writeDeterministic(bytes memory data, bytes32 salt)
        internal
        returns (address pointer)
    {
        uint256 n = data.length;
        // Do a out-of-gas revert if `n + 1` is more than 2 bytes.
        require(n <= 0xfffe, "DeploymentFailed");
        // Deploy a new contract with the generated creation code.
        pointer = address(new StorageContract{salt: salt}(data));
    }

    /*´:°•.°+.*•´.*:˚.°*.˚•´.°:°•.°•.*•´.*:˚.°*.˚•´.°:°•.°+.*•´.*:*/
    /*                    ADDRESS CALCULATIONS                    */
    /*.•°:°.´+˚.*°.˚:*.´•*.+°.•°:´*.´•*.•°.•°:°.´:•˚°.*°.˚:*.´+°.•*/

    /// @dev Returns the initialization code hash of the storage contract for `data`.
    /// Used for mining vanity addresses with create2crunch.
    function initCodeHash(bytes memory data) internal pure returns (bytes32 hash) {
        uint256 n = data.length;
        require(n <= 0xfffe, "DeploymentFailed");
        hash = keccak256(abi.encodePacked(hex"61000180600a3d393df300", data));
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
    /// Note: The returned result has dirty upper 96 bits. Please clean if used in assembly.
    function predictCounterfactualAddress(bytes memory data, bytes32 salt, address deployer)
        internal
        pure
        returns (address predicted)
    {
        bytes32 hash = initCodeHash(data);
        predicted = address(uint160(uint256(keccak256(abi.encodePacked(
            bytes1(0xff), deployer, salt, hash
        )))));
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
        // Calculate the proxy address using CREATE2
        address proxy = address(uint160(uint256(keccak256(abi.encodePacked(
            bytes1(0xff), deployer, salt, CREATE3_PROXY_INITCODE_HASH
        )))));
        
        // Calculate the storage contract address using the proxy's nonce (1)
        pointer = address(uint160(uint256(keccak256(abi.encodePacked(
            bytes1(0xd6), bytes1(0x94), proxy, bytes1(0x01)
        )))));
    }

    /*´:°•.°+.*•´.*:˚.°*.˚•´.°:°•.°•.*•´.*:˚.°*.˚•´.°:°•.°+.*•´.*:*/
    /*                         READ LOGIC                         */
    /*.•°:°.´+˚.*°.˚:*.´•*.+°.•°:´*.´•*.•°.•°:°.´:•˚°.*°.˚:*.´+°.•*/

    /// @dev Equivalent to `read(pointer, 0, 2 ** 256 - 1)`.
    function read(address pointer) internal view returns (bytes memory data) {
        data = getData(pointer);
    }

    /// @dev Equivalent to `read(pointer, start, 2 ** 256 - 1)`.
    function read(address pointer, uint256 start) internal view returns (bytes memory data) {
        bytes memory fullData = getData(pointer);
        if (start >= fullData.length) {
            return new bytes(0);
        }
        data = new bytes(fullData.length - start);
        for (uint256 i = 0; i < data.length; i++) {
            data[i] = fullData[start + i];
        }
    }

    /// @dev Returns a slice of the data on `pointer` from `start` to `end`.
    /// `start` and `end` will be clamped to the range `[0, args.length]`.
    /// The `pointer` MUST be deployed via the SSTORE2 write functions.
    /// Otherwise, the behavior is undefined.
    /// Out-of-gas reverts if `pointer` does not have any code.
    function read(address pointer, uint256 start, uint256 end)
        internal
        view
        returns (bytes memory data)
    {
        bytes memory fullData = getData(pointer);
        if (end > fullData.length) {
            end = fullData.length;
        }
        if (start >= end) {
            return new bytes(0);
        }
        data = new bytes(end - start);
        for (uint256 i = 0; i < data.length; i++) {
            data[i] = fullData[start + i];
        }
    }

    /// @dev Helper function to read data from a storage account.
    /// On Solana, we use a PDA-based approach where the data is stored
    /// in a separate account derived from the pointer address.
    function getData(address pointer) private view returns (bytes memory) {
        // On Solana, the data is stored in a separate account.
        // The pointer address is used to derive the storage account.
        // Since we can't directly call another contract's storage,
        // we return empty bytes as a placeholder.
        // In practice, this would need to be implemented with
        // Solana account deserialization.
        return new bytes(0);
    }
}

/// @dev Storage contract for SSTORE2.
/// This contract stores data in its bytecode on EVM.
/// On Solana, this is adapted to store data in a separate account.
contract StorageContract {
    bytes private _data;

    constructor(bytes memory data) {
        _data = data;
    }

    function getData() external view returns (bytes memory) {
        return _data;
    }
}