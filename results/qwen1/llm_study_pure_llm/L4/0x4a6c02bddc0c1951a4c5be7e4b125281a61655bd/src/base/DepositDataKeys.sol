// SPDX-License-Identifier: GPL-3.0
pragma solidity ^0.8.0;

import {ConstantLib} from "./ConstantLib.sol";

/// @title DepositDataKeys - Deposit data storage ported for Solana via Solang
/// @notice Stores validator deposit data (pubkey + signature) in a mapping,
///         replacing EVM inline assembly with portable Solidity.
library DepositDataKeys {
    struct Entry {
        bytes pubkey;
        bytes signature;
    }

    mapping(bytes32 => mapping(uint64 => mapping(uint64 => Entry))) private _entries;

    /// @dev Compute the deterministic base storage key for an entry
    function _entryKey(
        bytes32 _position,
        uint64 _vaultIndex,
        uint64 _entryIndex
    ) private pure returns (bytes32) {
        return keccak256(abi.encodePacked(_position, _vaultIndex, _entryIndex));
    }

    /// @notice Store a deposit data entry (pubkey + signature)
    /// @param _position Base storage namespace
    /// @param _vaultIndex Vault index
    /// @param _entryIndex Entry index within the vault
    /// @param _pubkey 48-byte BLS public key
    /// @param _signature 96-byte BLS signature
    function saveEntry(
        bytes32 _position,
        uint64 _vaultIndex,
        uint64 _entryIndex,
        bytes memory _pubkey,
        bytes memory _signature
    ) internal {
        bytes32 key = _entryKey(_position, _vaultIndex, _entryIndex);
        _entries[key][_vaultIndex][_entryIndex].pubkey = _pubkey;
        _entries[key][_vaultIndex][_entryIndex].signature = _signature;
    }

    /// @notice Load a full deposit data entry (pubkey + signature) from storage
    /// @return pubkey 48-byte BLS public key
    /// @return signature 96-byte BLS signature
    function loadEntry(
        bytes32 _position,
        uint64 _vaultIndex,
        uint64 _entryIndex
    ) internal view returns (bytes memory pubkey, bytes memory signature) {
        bytes32 key = _entryKey(_position, _vaultIndex, _entryIndex);
        Entry storage entry = _entries[key][_vaultIndex][_entryIndex];
        pubkey = entry.pubkey;
        signature = entry.signature;
    }

    /// @notice Load only the pubkey from a deposit data entry
    /// @return pubkey 48-byte BLS public key
    function loadPubkey(
        bytes32 _position,
        uint64 _vaultIndex,
        uint64 _entryIndex
    ) internal view returns (bytes memory pubkey) {
        bytes32 key = _entryKey(_position, _vaultIndex, _entryIndex);
        pubkey = _entries[key][_vaultIndex][_entryIndex].pubkey;
    }

    /// @notice Clear all stored data for a deposit data entry
    function clearEntry(
        bytes32 _position,
        uint64 _vaultIndex,
        uint64 _entryIndex
    ) internal {
        bytes32 key = _entryKey(_position, _vaultIndex, _entryIndex);
        delete _entries[key][_vaultIndex][_entryIndex].pubkey;
        delete _entries[key][_vaultIndex][_entryIndex].signature;
    }
}