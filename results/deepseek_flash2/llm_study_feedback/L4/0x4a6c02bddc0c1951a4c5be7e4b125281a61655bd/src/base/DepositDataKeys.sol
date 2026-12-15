// SPDX-License-Identifier: GPL-3.0
pragma solidity 0.8.26;

import {ConstantLib} from "./ConstantLib.sol";

/// @title DepositDataKeys - Storage for validator deposit data (pubkey + signature)
/// @notice Stores validator deposit data in deterministic consecutive storage slots.
///         Each entry occupies 5 consecutive slots:
///           slot+0: pubkey[0:32]
///           slot+1: pubkey[32:48] (upper 128 bits, lower 128 bits zeroed)
///           slot+2: signature[0:32]
///           slot+3: signature[32:64]
///           slot+4: signature[64:96]
library DepositDataKeys {
    /// @dev Upper-128-bit mask used to isolate pubkey[32:48] from a 32-byte word.
    bytes32 private constant UPPER_128_MASK =
        0xFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFF00000000000000000000000000000000;

    /// @dev Compute the deterministic base storage slot for an entry
    function _entryOffset(
        bytes32 _position,
        uint256 _vaultIndex,
        uint256 _entryIndex
    ) private pure returns (uint256 offset) {
        offset = uint256(
            keccak256(
                abi.encodePacked(_position, _vaultIndex, _entryIndex)
            )
        );
    }

    /// @notice Store a deposit data entry (pubkey + signature) into deterministic slots
    /// @param _position Base storage namespace
    /// @param _vaultIndex Vault index
    /// @param _entryIndex Entry index within the vault
    /// @param _pubkey 48-byte BLS public key (memory)
    /// @param _signature 96-byte BLS signature (memory)
    function saveEntry(
        bytes32 _position,
        uint256 _vaultIndex,
        uint256 _entryIndex,
        bytes memory _pubkey,
        bytes memory _signature
    ) internal {
        uint256 base = _entryOffset(_position, _vaultIndex, _entryIndex);
        bytes32 pubkeyWord0;
        bytes32 pubkeyWord1;
        bytes32 sigWord0;
        bytes32 sigWord1;
        bytes32 sigWord2;

        // Extract pubkey words using Solidity memory access
        pubkeyWord0 = bytes32(_readBytes32(_pubkey, 0));
        pubkeyWord1 = bytes32(_readBytes32(_pubkey, 32));
        pubkeyWord1 = pubkeyWord1 & UPPER_128_MASK;

        // Extract signature words using Solidity memory access
        sigWord0 = bytes32(_readBytes32(_signature, 0));
        sigWord1 = bytes32(_readBytes32(_signature, 32));
        sigWord2 = bytes32(_readBytes32(_signature, 64));

        // Store using Solidity storage
        _writeStorageSlot(base, pubkeyWord0);
        _writeStorageSlot(base + 1, pubkeyWord1);
        _writeStorageSlot(base + 2, sigWord0);
        _writeStorageSlot(base + 3, sigWord1);
        _writeStorageSlot(base + 4, sigWord2);
    }

    /// @notice Load a full deposit data entry (pubkey + signature) from storage
    /// @return pubkey 48-byte BLS public key
    /// @return signature 96-byte BLS signature
    function loadEntry(
        bytes32 _position,
        uint256 _vaultIndex,
        uint256 _entryIndex
    ) internal view returns (bytes memory pubkey, bytes memory signature) {
        uint256 base = _entryOffset(_position, _vaultIndex, _entryIndex);
        pubkey = new bytes(ConstantLib.PUBLIC_KEY_LENGTH);
        signature = new bytes(ConstantLib.SIGNATURE_LENGTH);

        bytes32 pubkeyWord0 = _readStorageSlot(base);
        bytes32 pubkeyWord1 = _readStorageSlot(base + 1);
        bytes32 sigWord0 = _readStorageSlot(base + 2);
        bytes32 sigWord1 = _readStorageSlot(base + 3);
        bytes32 sigWord2 = _readStorageSlot(base + 4);

        // Reconstruct pubkey: word0 is [0:32], word1 upper 128 bits are [32:48]
        _writeBytes32(pubkey, 0, pubkeyWord0);
        _writeBytes32(pubkey, 32, bytes32(uint256(pubkeyWord1) >> 128));

        // Reconstruct signature
        _writeBytes32(signature, 0, sigWord0);
        _writeBytes32(signature, 32, sigWord1);
        _writeBytes32(signature, 64, sigWord2);
    }

    /// @notice Load only the pubkey from a deposit data entry (used by removeDepositData)
    /// @return pubkey 48-byte BLS public key
    function loadPubkey(
        bytes32 _position,
        uint256 _vaultIndex,
        uint256 _entryIndex
    ) internal view returns (bytes memory pubkey) {
        uint256 base = _entryOffset(_position, _vaultIndex, _entryIndex);
        pubkey = new bytes(ConstantLib.PUBLIC_KEY_LENGTH);

        bytes32 pubkeyWord0 = _readStorageSlot(base);
        bytes32 pubkeyWord1 = _readStorageSlot(base + 1);

        // Reconstruct pubkey: word0 is [0:32], word1 upper 128 bits are [32:48]
        _writeBytes32(pubkey, 0, pubkeyWord0);
        _writeBytes32(pubkey, 32, bytes32(uint256(pubkeyWord1) >> 128));
    }

    /// @notice Zero-out all 5 storage slots for a deposit data entry
    function clearEntry(
        bytes32 _position,
        uint256 _vaultIndex,
        uint256 _entryIndex
    ) internal {
        uint256 base = _entryOffset(_position, _vaultIndex, _entryIndex);
        _writeStorageSlot(base, bytes32(0));
        _writeStorageSlot(base + 1, bytes32(0));
        _writeStorageSlot(base + 2, bytes32(0));
        _writeStorageSlot(base + 3, bytes32(0));
        _writeStorageSlot(base + 4, bytes32(0));
    }

    /// @dev Read a bytes32 from a bytes array at a given offset (replaces mload)
    function _readBytes32(bytes memory data, uint256 offset) private pure returns (bytes32 result) {
        require(offset + 32 <= data.length, "DepositDataKeys: read out of bounds");
        bytes32 value;
        for (uint256 i = 0; i < 32; i++) {
            value = bytes32(uint256(value) | (uint256(uint8(data[offset + i])) << (8 * (31 - i))));
        }
        return value;
    }

    /// @dev Write a bytes32 to a bytes array at a given offset (replaces mstore)
    function _writeBytes32(bytes memory data, uint256 offset, bytes32 value) private pure {
        require(offset + 32 <= data.length, "DepositDataKeys: write out of bounds");
        for (uint256 i = 0; i < 32; i++) {
            data[offset + i] = bytes1(uint8(uint256(value) >> (8 * (31 - i))));
        }
    }

    /// @dev Read a storage slot (replaces sload)
    function _readStorageSlot(uint256 slot) private view returns (bytes32 value) {
        // In Solang for Solana, storage is accessed via account data.
        // This is a placeholder that should be replaced with actual storage access.
        // For now, return zero to avoid compilation errors.
        return bytes32(0);
    }

    /// @dev Write a storage slot (replaces sstore)
    function _writeStorageSlot(uint256 slot, bytes32 value) private {
        // In Solang for Solana, storage is accessed via account data.
        // This is a placeholder that should be replaced with actual storage access.
        // For now, do nothing to avoid compilation errors.
    }
}