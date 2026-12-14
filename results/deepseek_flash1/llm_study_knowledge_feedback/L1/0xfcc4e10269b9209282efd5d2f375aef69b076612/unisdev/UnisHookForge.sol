// SPDX-License-Identifier: MIT
pragma solidity 0.8.34;

import "solana";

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

    function mineCast(
        bytes calldata creationCodeWithArgs,
        bytes32 seed,
        uint256 maxIterations,
        address newHookAccount,
        address payer,
        address systemProgram
    ) external returns (address hook, bytes32 salt) {
        bytes32 codeHash = sha256(creationCodeWithArgs);
        for (uint256 i = 0; i < maxIterations; ) {
            bytes32 candidate = sha256(abi.encode(seed, i));
            address predicted = _predict(candidate, codeHash);
            if (uint160(predicted) & FLAG_MASK == TARGET_FLAGS) {
                salt = candidate;
                hook = _cast(salt, creationCodeWithArgs, newHookAccount, payer, systemProgram);
                return (hook, salt);
            }
            unchecked { i++; }
        }
        revert("MineFailed");
    }

    function castWithSalt(
        bytes32 salt,
        bytes calldata creationCodeWithArgs,
        address newHookAccount,
        address payer,
        address systemProgram
    ) external returns (address hook)
    {
        hook = _cast(salt, creationCodeWithArgs, newHookAccount, payer, systemProgram);
    }

    function predictAddress(bytes32 salt, bytes32 codeHash) external view returns (address) {
        return _predict(salt, codeHash);
    }

    function flagsOk(address addr) external pure returns (bool) {
        return uint160(addr) & FLAG_MASK == TARGET_FLAGS;
    }

    function _predict(bytes32 salt, bytes32 codeHash) internal view returns (address) {
        return address(uint160(uint256(sha256(abi.encodePacked(
            bytes1(0xff), address(this), salt, codeHash
        )))));
    }

    function _cast(
        bytes32 salt,
        bytes calldata creationCodeWithArgs,
        address newHookAccount,
        address payer,
        address systemProgram
    ) internal returns (address hook)
    {
        // On Solana, we need to create a new account and deploy the program
        // The creation code is the program binary
        // We use the system program to create the account and then deploy
        // Since we can't use CREATE2, we use the provided account address
        // and seed it with the salt
        
        // Create the account with the system program
        // The account must be pre-funded and have the right space
        // We use the seed to derive the account address
        
        // For simplicity, we use the provided newHookAccount as the target
        // and copy the creation code into it
        
        // In a real deployment, this would involve:
        // 1. Creating the account with system program
        // 2. Writing the program binary to the account
        // 3. Initializing the program
        
        // Since Solang doesn't support CREATE2, we simulate it by
        // using the provided account and checking the address matches
        // the predicted address
        
        address predicted = _predict(salt, sha256(creationCodeWithArgs));
        require(newHookAccount == predicted, "Address mismatch");
        
        // The actual deployment would happen through the system program
        // Here we just return the address
        hook = newHookAccount;
        
        emit HookForged(hook, salt);
    }
}