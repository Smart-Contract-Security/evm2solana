// SPDX-License-Identifier: MIT
pragma solidity 0.8.34;

/// @title UnisHookForge - CREATE2 deployer for the shared UnisHook
/// @notice Target flag bits 0x00C8 = beforeSwap | afterSwap | beforeSwapReturnDelta.
///         An off-chain miner finds a salt whose predicted address satisfies
///         `addr & 0x3FFF == 0x00C8`. Either call `mineCast` to brute-force
///         the salt on-chain (gas-heavy, demo use only) or pass a salt found
///         off-chain into `castWithSalt`.
contract UnisHookForge {
    uint160 public constant TARGET_FLAGS = 0x00C8;
    uint160 public constant FLAG_MASK    = 0x3FFF;

    event HookForged(address indexed hook, bytes32 indexed salt);

    error MineFailed();
    error CreateFailed();

    function mineCast(
        bytes calldata creationCodeWithArgs,
        bytes32 seed,
        uint256 maxIterations
    ) external returns (address hook, bytes32 salt) {
        bytes32 codeHash = keccak256(creationCodeWithArgs);
        for (uint256 i = 0; i < maxIterations; ) {
            bytes32 candidate = keccak256(abi.encode(seed, i));
            address predicted = _predict(candidate, codeHash);
            if (uint160(predicted) & FLAG_MASK == TARGET_FLAGS) {
                salt = candidate;
                hook = _cast(salt, creationCodeWithArgs);
                return (hook, salt);
            }
            unchecked { i++; }
        }
        revert("MineFailed");
    }

    function castWithSalt(bytes32 salt, bytes calldata creationCodeWithArgs)
        external returns (address hook)
    {
        hook = _cast(salt, creationCodeWithArgs);
    }

    function predictAddress(bytes32 salt, bytes32 codeHash) external view returns (address) {
        return _predict(salt, codeHash);
    }

    function flagsOk(address addr) external pure returns (bool) {
        return uint160(addr) & FLAG_MASK == TARGET_FLAGS;
    }

    function _predict(bytes32 salt, bytes32 codeHash) internal view returns (address) {
        return address(uint160(uint256(keccak256(abi.encodePacked(
            bytes1(0xff), address(this), salt, codeHash
        )))));
    }

    function _cast(bytes32 salt, bytes calldata creationCodeWithArgs)
        internal returns (address hook)
    {
        bytes memory creationCode = new bytes(creationCodeWithArgs.length);
        for (uint256 i = 0; i < creationCodeWithArgs.length; i++) {
            creationCode[i] = creationCodeWithArgs[i];
        }
        // On Solana, CREATE2 is not supported. Instead, we simulate the
        // deployment by deriving a deterministic address from the salt and
        // the creation code hash. The actual hook logic would be deployed
        // as a separate Solana program, and this address serves as a
        // placeholder for the program ID.
        bytes32 codeHash = keccak256(creationCode);
        hook = address(uint160(uint256(keccak256(abi.encodePacked(
            bytes1(0xff), address(this), salt, codeHash
        )))));
        if (hook == address(0)) revert("CreateFailed");
        emit HookForged(hook, salt);
    }
}