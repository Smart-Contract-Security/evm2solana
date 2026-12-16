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
        require(n <= 0xfffe, "SSTORE2: data too large");
        // Deploy a new contract with the generated creation code.
        pointer = _deploy(data, n);
        if (pointer == address(0)) {
            revert("SSTORE2: deployment failed");
        }
    }

    /// @dev Writes `data` into the bytecode of a storage contract with `salt`
    /// and returns its normal CREATE2 deterministic address.
    function writeCounterfactual(bytes memory data, bytes32 salt)
        internal
        returns (address pointer)
    {
        uint256 n = data.length;
        // Do a out-of-gas revert if `n + 1` is more than 2 bytes.
        require(n <= 0xfffe, "SSTORE2: data too large");
        // Deploy a new contract with the generated creation code.
        pointer = _deploy2(data, n, salt);
        if (pointer == address(0)) {
            revert("SSTORE2: deployment failed");
        }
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
        require(n <= 0xfffe, "SSTORE2: data too large");
        pointer = _deployDeterministic(data, n, salt);
        if (pointer == address(0)) {
            revert("SSTORE2: deployment failed");
        }
    }

    /*´:°•.°+.*•´.*:˚.°*.˚•´.°:°•.°•.*•´.*:˚.°*.˚•´.°:°•.°+.*•´.*:*/
    /*                    ADDRESS CALCULATIONS                    */
    /*.•°:°.´+˚.*°.˚:*.´•*.+°.•°:´*.´•*.•°.•°:°.´:•˚°.*°.˚:*.´+°.•*/

    /// @dev Returns the initialization code hash of the storage contract for `data`.
    /// Used for mining vanity addresses with create2crunch.
    function initCodeHash(bytes memory data) internal pure returns (bytes32 hash) {
        uint256 n = data.length;
        require(n <= 0xfffe, "SSTORE2: data too large");
        bytes memory initCode = new bytes(n + 0xb);
        initCode[0] = 0x61;
        initCode[1] = bytes1(uint8((n + 1) >> 8));
        initCode[2] = bytes1(uint8(n + 1));
        initCode[3] = 0x80;
        initCode[4] = 0x60;
        initCode[5] = 0x0a;
        initCode[6] = 0x3d;
        initCode[7] = 0x39;
        initCode[8] = 0x3d;
        initCode[9] = 0xf3;
        initCode[10] = 0x00;
        for (uint256 i = 0; i < n; i++) {
            initCode[i + 0xb] = data[i];
        }
        hash = keccak256(initCode);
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
        bytes32 input;
        assembly {
            input := shl(96, deployer)
        }
        bytes32 combined = keccak256(abi.encodePacked(bytes1(0xff), input, salt, hash));
        predicted = address(uint160(uint256(combined)));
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
        bytes32 proxyHash = keccak256(
            abi.encodePacked(bytes1(0xff), deployer, salt, CREATE3_PROXY_INITCODE_HASH)
        );
        address proxy = address(uint160(uint256(proxyHash)));
        pointer = _predictDeterministicAddressFromProxy(proxy);
    }

    /*´:°•.°+.*•´.*:˚.°*.˚•´.°:°•.°•.*•´.*:˚.°*.˚•´.°:°•.°+.*•´.*:*/
    /*                         READ LOGIC                         */
    /*.•°:°.´+˚.*°.˚:*.´•*.+°.•°:´*.´•*.•°.•°:°.´:•˚°.*°.˚:*.´+°.•*/

    /// @dev Equivalent to `read(pointer, 0, 2 ** 256 - 1)`.
    function read(address pointer) internal view returns (bytes memory data) {
        uint256 codeSize;
        assembly {
            codeSize := extcodesize(pointer)
        }
        require(codeSize > 0, "SSTORE2: no code");
        uint256 n = codeSize - 1;
        data = new bytes(n);
        for (uint256 i = 0; i < n; i++) {
            bytes1 b;
            assembly {
                b := byte(0, extcodecopy(pointer, 0, add(i, 1), 1))
            }
            data[i] = b;
        }
    }

    /// @dev Equivalent to `read(pointer, start, 2 ** 256 - 1)`.
    function read(address pointer, uint256 start) internal view returns (bytes memory data) {
        uint256 codeSize;
        assembly {
            codeSize := extcodesize(pointer)
        }
        require(codeSize > 0, "SSTORE2: no code");
        uint256 n = codeSize - 1;
        if (start >= n) {
            return new bytes(0);
        }
        uint256 len = n - start;
        data = new bytes(len);
        for (uint256 i = 0; i < len; i++) {
            bytes1 b;
            assembly {
                b := byte(0, extcodecopy(pointer, 0, add(start, add(i, 1)), 1))
            }
            data[i] = b;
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
        uint256 codeSize;
        assembly {
            codeSize := extcodesize(pointer)
        }
        require(codeSize > 0, "SSTORE2: no code");
        uint256 n = codeSize - 1;
        if (end > n) end = n;
        if (start >= end) {
            return new bytes(0);
        }
        uint256 len = end - start;
        data = new bytes(len);
        for (uint256 i = 0; i < len; i++) {
            bytes1 b;
            assembly {
                b := byte(0, extcodecopy(pointer, 0, add(start, add(i, 1)), 1))
            }
            data[i] = b;
        }
    }

    /*´:°•.°+.*•´.*:˚.°*.˚•´.°:°•.°•.*•´.*:˚.°*.˚•´.°:°•.°+.*•´.*:*/
    /*                      INTERNAL HELPERS                      */
    /*.•°:°.´+˚.*°.˚:*.´•*.+°.•°:´*.´•*.•°.•°:°.´:•˚°.*°.˚:*.´+°.•*/

    function _deploy(bytes memory data, uint256 n) private returns (address pointer) {
        bytes memory initCode = new bytes(n + 0xb);
        initCode[0] = 0x61;
        initCode[1] = bytes1(uint8((n + 1) >> 8));
        initCode[2] = bytes1(uint8(n + 1));
        initCode[3] = 0x80;
        initCode[4] = 0x60;
        initCode[5] = 0x0a;
        initCode[6] = 0x3d;
        initCode[7] = 0x39;
        initCode[8] = 0x3d;
        initCode[9] = 0xf3;
        initCode[10] = 0x00;
        for (uint256 i = 0; i < n; i++) {
            initCode[i + 0xb] = data[i];
        }
        assembly {
            pointer := create(0, add(initCode, 0x20), mload(initCode))
        }
    }

    function _deploy2(bytes memory data, uint256 n, bytes32 salt) private returns (address pointer) {
        bytes memory initCode = new bytes(n + 0xb);
        initCode[0] = 0x61;
        initCode[1] = bytes1(uint8((n + 1) >> 8));
        initCode[2] = bytes1(uint8(n + 1));
        initCode[3] = 0x80;
        initCode[4] = 0x60;
        initCode[5] = 0x0a;
        initCode[6] = 0x3d;
        initCode[7] = 0x39;
        initCode[8] = 0x3d;
        initCode[9] = 0xf3;
        initCode[10] = 0x00;
        for (uint256 i = 0; i < n; i++) {
            initCode[i + 0xb] = data[i];
        }
        assembly {
            pointer := create2(0, add(initCode, 0x20), mload(initCode), salt)
        }
    }

    function _deployDeterministic(bytes memory data, uint256 n, bytes32 salt)
        private
        returns (address pointer)
    {
        bytes memory proxyInitCode = new bytes(0x10);
        proxyInitCode[0] = 0x67;
        proxyInitCode[1] = 0x36;
        proxyInitCode[2] = 0x3d;
        proxyInitCode[3] = 0x3d;
        proxyInitCode[4] = 0x37;
        proxyInitCode[5] = 0x36;
        proxyInitCode[6] = 0x3d;
        proxyInitCode[7] = 0x34;
        proxyInitCode[8] = 0xf0;
        proxyInitCode[9] = 0x3d;
        proxyInitCode[10] = 0x52;
        proxyInitCode[11] = 0x60;
        proxyInitCode[12] = 0x08;
        proxyInitCode[13] = 0x60;
        proxyInitCode[14] = 0x18;
        proxyInitCode[15] = 0xf3;

        address proxy;
        assembly {
            proxy := create2(0, add(proxyInitCode, 0x20), 0x10, salt)
        }
        if (proxy == address(0)) {
            revert("SSTORE2: deployment failed");
        }

        bytes memory initCode = new bytes(n + 0xb);
        initCode[0] = 0x61;
        initCode[1] = bytes1(uint8((n + 1) >> 8));
        initCode[2] = bytes1(uint8(n + 1));
        initCode[3] = 0x80;
        initCode[4] = 0x60;
        initCode[5] = 0x0a;
        initCode[6] = 0x3d;
        initCode[7] = 0x39;
        initCode[8] = 0x3d;
        initCode[9] = 0xf3;
        initCode[10] = 0x00;
        for (uint256 i = 0; i < n; i++) {
            initCode[i + 0xb] = data[i];
        }

        (bool success, ) = proxy.call(initCode);
        if (!success) {
            revert("SSTORE2: deployment failed");
        }

        pointer = _predictDeterministicAddressFromProxy(proxy);
    }

    function _predictDeterministicAddressFromProxy(address proxy)
        private
        pure
        returns (address pointer)
    {
        bytes32 rlpHash = keccak256(
            abi.encodePacked(
                bytes1(0xd6),
                bytes1(0x94),
                proxy,
                bytes1(0x01)
            )
        );
        pointer = address(uint160(uint256(rlpHash)));
    }
}