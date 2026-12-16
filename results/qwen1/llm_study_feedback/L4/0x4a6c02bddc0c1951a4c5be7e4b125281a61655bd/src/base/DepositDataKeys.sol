// SPDX-License-Identifier: GPL-3.0
pragma solidity ^0.8.0;

import {ConstantLib} from "./ConstantLib.sol";

/// @title DepositDataKeys - Deposit data storage ported for Solana/Solang
/// @notice Stores validator deposit data (pubkey + signature) in a struct array,
///         replacing EVM assembly-based slot manipulation with Solang-compatible storage.
library DepositDataKeys {
    struct Entry {
        bytes pubkey;
        bytes signature;
    }

    /// @notice Store a deposit data entry (pubkey + signature) into deterministic storage
    /// @param _entries The storage mapping reference
    /// @param _position Base storage namespace
    /// @param _vaultIndex Vault index
    /// @param _entryIndex Entry index within the vault
    /// @param _pubkey 48-byte BLS public key
    /// @param _signature 96-byte BLS signature
    function saveEntry(
        mapping(bytes32 => mapping(uint256 => mapping(uint256 => Entry))) storage _entries,
        bytes32 _position,
        uint256 _vaultIndex,
        uint256 _entryIndex,
        bytes memory _pubkey,
        bytes memory _signature
    ) internal {
        _entries[_position][_vaultIndex][_entryIndex].pubkey = _pubkey;
        _entries[_position][_vaultIndex][_entryIndex].signature = _signature;
    }

    /// @notice Load a full deposit data entry (pubkey + signature) from storage
    /// @param _entries The storage mapping reference
    /// @return pubkey 48-byte BLS public key
    /// @return signature 96-byte BLS signature
    function loadEntry(
        mapping(bytes32 => mapping(uint256 => mapping(uint256 => Entry))) storage _entries,
        bytes32 _position,
        uint256 _vaultIndex,
        uint256 _entryIndex
    ) internal view returns (bytes memory pubkey, bytes memory signature) {
        pubkey = _entries[_position][_vaultIndex][_entryIndex].pubkey;
        signature = _entries[_position][_vaultIndex][_entryIndex].signature;
    }

    /// @notice Load only the pubkey from a deposit data entry (used by removeDepositData)
    /// @param _entries The storage mapping reference
    /// @return pubkey 48-byte BLS public key
    function loadPubkey(
        mapping(bytes32 => mapping(uint256 => mapping(uint256 => Entry))) storage _entries,
        bytes32 _position,
        uint256 _vaultIndex,
        uint256 _entryIndex
    ) internal view returns (bytes memory pubkey) {
        pubkey = _entries[_position][_vaultIndex][_entryIndex].pubkey;
    }

    /// @notice Clear the deposit data entry
    /// @param _entries The storage mapping reference
    function clearEntry(
        mapping(bytes32 => mapping(uint256 => mapping(uint256 => Entry))) storage _entries,
        bytes32 _position,
        uint256 _vaultIndex,
        uint256 _entryIndex
    ) internal {
        delete _entries[_position][_vaultIndex][_entryIndex];
    }
}