// SPDX-License-Identifier: GPL-3.0
pragma solidity 0.8.26;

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

    /// @dev Public key length in bytes
    uint256 private constant PUBLIC_KEY_LENGTH = 48;

    /// @dev Signature length in bytes
    uint256 private constant SIGNATURE_LENGTH = 96;

    /// @dev Compute the deterministic base storage slot for an entry
    function _entryOffset(
        bytes32 _position,
        uint256 _vaultIndex,
        uint256 _entryIndex
    ) private pure returns (uint256 offset) {
        bytes32[] memory inputs = new bytes32[](3);
        inputs[0] = _position;
        inputs[1] = bytes32(_vaultIndex);
        inputs[2] = bytes32(_entryIndex);
        offset = uint256(keccak256(abi.encodePacked(inputs)));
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
        
        // Store pubkey[0:32] in slot base
        bytes32 pubkeyWord0 = _readBytes32(_pubkey, 0);
        _storeSlot(base, pubkeyWord0);
        
        // Store pubkey[32:48] in slot base+1 (upper 128 bits)
        bytes32 pubkeyWord1 = _readBytes32(_pubkey, 32);
        _storeSlot(base + 1, pubkeyWord1 & UPPER_128_MASK);
        
        // Store signature[0:32] in slot base+2
        bytes32 sigWord0 = _readBytes32(_signature, 0);
        _storeSlot(base + 2, sigWord0);
        
        // Store signature[32:64] in slot base+3
        bytes32 sigWord1 = _readBytes32(_signature, 32);
        _storeSlot(base + 3, sigWord1);
        
        // Store signature[64:96] in slot base+4
        bytes32 sigWord2 = _readBytes32(_signature, 64);
        _storeSlot(base + 4, sigWord2);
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
        pubkey = new bytes(PUBLIC_KEY_LENGTH);
        signature = new bytes(SIGNATURE_LENGTH);
        
        // Load pubkey
        bytes32 pubkeyWord0 = _loadSlot(base);
        bytes32 pubkeyWord1 = _loadSlot(base + 1);
        
        // Write pubkey[0:32] at data offset 0
        _writeBytes32(pubkey, 0, pubkeyWord0);
        // Write pubkey[32:48] at data offset 32 (upper 128 bits of pubkeyWord1)
        bytes32 pubkeyUpper = pubkeyWord1 & UPPER_128_MASK;
        _writeBytes32(pubkey, 32, pubkeyUpper);
        
        // Load signature
        bytes32 sigWord0 = _loadSlot(base + 2);
        bytes32 sigWord1 = _loadSlot(base + 3);
        bytes32 sigWord2 = _loadSlot(base + 4);
        
        _writeBytes32(signature, 0, sigWord0);
        _writeBytes32(signature, 32, sigWord1);
        _writeBytes32(signature, 64, sigWord2);
    }

    /// @notice Load only the pubkey from a deposit data entry
    /// @return pubkey 48-byte BLS public key
    function loadPubkey(
        bytes32 _position,
        uint256 _vaultIndex,
        uint256 _entryIndex
    ) internal view returns (bytes memory pubkey) {
        uint256 base = _entryOffset(_position, _vaultIndex, _entryIndex);
        pubkey = new bytes(PUBLIC_KEY_LENGTH);
        
        bytes32 pubkeyWord0 = _loadSlot(base);
        bytes32 pubkeyWord1 = _loadSlot(base + 1);
        
        _writeBytes32(pubkey, 0, pubkeyWord0);
        bytes32 pubkeyUpper = pubkeyWord1 & UPPER_128_MASK;
        _writeBytes32(pubkey, 32, pubkeyUpper);
    }

    /// @notice Zero-out all 5 storage slots for a deposit data entry
    function clearEntry(
        bytes32 _position,
        uint256 _vaultIndex,
        uint256 _entryIndex
    ) internal {
        uint256 base = _entryOffset(_position, _vaultIndex, _entryIndex);
        _storeSlot(base, bytes32(0));
        _storeSlot(base + 1, bytes32(0));
        _storeSlot(base + 2, bytes32(0));
        _storeSlot(base + 3, bytes32(0));
        _storeSlot(base + 4, bytes32(0));
    }

    /// @dev Store a value in a storage slot
    function _storeSlot(uint256 slot, bytes32 value) private {
        // Use inline assembly for storage operations
        assembly {
            sstore(slot, value)
        }
    }

    /// @dev Load a value from a storage slot
    function _loadSlot(uint256 slot) private view returns (bytes32 value) {
        // Use inline assembly for storage operations
        assembly {
            value := sload(slot)
        }
    }

    /// @dev Read a bytes32 value from a bytes array at a given offset
    function _readBytes32(bytes memory data, uint256 offset) private pure returns (bytes32 result) {
        require(offset + 32 <= data.length, "DepositDataKeys: read out of bounds");
        bytes32 word;
        for (uint256 i = 0; i < 32; i++) {
            word = (word << 8) | bytes32(uint256(uint8(data[offset + i])));
        }
        return word;
    }

    /// @dev Write a bytes32 value into a bytes array at a given offset
    function _writeBytes32(bytes memory data, uint256 offset, bytes32 value) private pure {
        require(offset + 32 <= data.length, "DepositDataKeys: write out of bounds");
        for (uint256 i = 0; i < 32; i++) {
            data[offset + i] = bytes1(uint8(uint256(value >> (248 - i * 8))));
        }
    }
}