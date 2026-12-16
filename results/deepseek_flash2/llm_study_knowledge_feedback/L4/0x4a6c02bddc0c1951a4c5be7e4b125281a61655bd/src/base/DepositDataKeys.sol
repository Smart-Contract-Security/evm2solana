// SPDX-License-Identifier: GPL-3.0
pragma solidity 0.8.26;

/// @title DepositDataKeys - Storage for validator deposit data (pubkey + signature)
/// @notice Stores validator deposit data (pubkey + signature) in deterministic consecutive
///         storage slots. Each entry occupies 5 consecutive slots:
///           slot+0: pubkey[0:32]
///           slot+1: pubkey[32:48] (upper 128 bits, lower 128 bits zeroed)
///           slot+2: signature[0:32]
///           slot+3: signature[32:64]
///           slot+4: signature[64:96]
library DepositDataKeys {
    /// @dev Upper-128-bit mask used to isolate pubkey[32:48] from a 32-byte word.
    bytes32 private constant UPPER_128_MASK =
        0xFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFF00000000000000000000000000000000;

    /// @dev Public key length constant (48 bytes for BLS)
    uint256 private constant PUBLIC_KEY_LENGTH = 48;

    /// @dev Signature length constant (96 bytes for BLS)
    uint256 private constant SIGNATURE_LENGTH = 96;

    /// @dev Compute the deterministic base storage slot for an entry
    function _entryOffset(
        bytes32 _position,
        uint256 _vaultIndex,
        uint256 _entryIndex
    ) private pure returns (uint256 offset) {
        // Use keccak256 for deterministic slot computation
        offset = uint256(
            keccak256(abi.encodePacked(_position, _vaultIndex, _entryIndex))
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
        
        // Store pubkey[0:32] in slot+0
        bytes32 pubkeyWord0;
        bytes32 pubkeyWord1;
        
        // Read pubkey bytes from memory
        pubkeyWord0 = bytes32(_pubkey[0:32]);
        pubkeyWord1 = bytes32(_pubkey[32:48]) << 128;
        
        // Store pubkey[32:48] in upper 128 bits of slot+1
        bytes32 pubkeyUpper = pubkeyWord1 & UPPER_128_MASK;
        
        // Store signature in slots+2, +3, +4
        bytes32 sigWord0;
        bytes32 sigWord1;
        bytes32 sigWord2;
        
        sigWord0 = bytes32(_signature[0:32]);
        sigWord1 = bytes32(_signature[32:64]);
        sigWord2 = bytes32(_signature[64:96]);
        
        // Store all values in storage
        bytes32 slot0 = bytes32(base);
        bytes32 slot1 = bytes32(base + 1);
        bytes32 slot2 = bytes32(base + 2);
        bytes32 slot3 = bytes32(base + 3);
        bytes32 slot4 = bytes32(base + 4);
        
        // Use storage mapping pattern for deterministic slots
        // Store via a temporary storage pointer approach
        assembly {
            // Store values using storage slots
            sstore(slot0, pubkeyWord0)
            sstore(slot1, pubkeyUpper)
            sstore(slot2, sigWord0)
            sstore(slot3, sigWord1)
            sstore(slot4, sigWord2)
        }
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
        
        bytes32 pubkeyWord0;
        bytes32 pubkeyWord1;
        bytes32 sigWord0;
        bytes32 sigWord1;
        bytes32 sigWord2;
        
        bytes32 slot0 = bytes32(base);
        bytes32 slot1 = bytes32(base + 1);
        bytes32 slot2 = bytes32(base + 2);
        bytes32 slot3 = bytes32(base + 3);
        bytes32 slot4 = bytes32(base + 4);
        
        assembly {
            pubkeyWord0 := sload(slot0)
            pubkeyWord1 := sload(slot1)
            sigWord0 := sload(slot2)
            sigWord1 := sload(slot3)
            sigWord2 := sload(slot4)
        }
        
        // Reconstruct pubkey: word0 is pubkey[0:32], upper 128 bits of word1 is pubkey[32:48]
        bytes32 pubkeyUpper = pubkeyWord1 & UPPER_128_MASK;
        bytes32 pubkeyShifted = pubkeyUpper >> 128;
        
        // Copy pubkey bytes to memory
        bytes32 pubkeyWord0Copy = pubkeyWord0;
        bytes32 pubkeyShiftedCopy = pubkeyShifted;
        
        assembly {
            // Store pubkey[0:32]
            mstore(add(pubkey, 0x20), pubkeyWord0Copy)
            // Store pubkey[32:48] (upper 128 bits of word1 shifted right)
            mstore(add(pubkey, 0x40), pubkeyShiftedCopy)
            
            // Store signature
            mstore(add(signature, 0x20), sigWord0)
            mstore(add(signature, 0x40), sigWord1)
            mstore(add(signature, 0x60), sigWord2)
        }
    }

    /// @notice Load only the pubkey from a deposit data entry (used by removeDepositData)
    /// @return pubkey 48-byte BLS public key
    function loadPubkey(
        bytes32 _position,
        uint256 _vaultIndex,
        uint256 _entryIndex
    ) internal view returns (bytes memory pubkey) {
        uint256 base = _entryOffset(_position, _vaultIndex, _entryIndex);
        pubkey = new bytes(PUBLIC_KEY_LENGTH);
        
        bytes32 pubkeyWord0;
        bytes32 pubkeyWord1;
        
        bytes32 slot0 = bytes32(base);
        bytes32 slot1 = bytes32(base + 1);
        
        assembly {
            pubkeyWord0 := sload(slot0)
            pubkeyWord1 := sload(slot1)
        }
        
        // Reconstruct pubkey: word0 is pubkey[0:32], upper 128 bits of word1 is pubkey[32:48]
        bytes32 pubkeyUpper = pubkeyWord1 & UPPER_128_MASK;
        bytes32 pubkeyShifted = pubkeyUpper >> 128;
        
        bytes32 pubkeyWord0Copy = pubkeyWord0;
        bytes32 pubkeyShiftedCopy = pubkeyShifted;
        
        assembly {
            // Store pubkey[0:32]
            mstore(add(pubkey, 0x20), pubkeyWord0Copy)
            // Store pubkey[32:48] (upper 128 bits of word1 shifted right)
            mstore(add(pubkey, 0x40), pubkeyShiftedCopy)
        }
    }

    /// @notice Zero-out all 5 storage slots for a deposit data entry
    function clearEntry(
        bytes32 _position,
        uint256 _vaultIndex,
        uint256 _entryIndex
    ) internal {
        uint256 base = _entryOffset(_position, _vaultIndex, _entryIndex);
        
        bytes32 slot0 = bytes32(base);
        bytes32 slot1 = bytes32(base + 1);
        bytes32 slot2 = bytes32(base + 2);
        bytes32 slot3 = bytes32(base + 3);
        bytes32 slot4 = bytes32(base + 4);
        
        assembly {
            sstore(slot0, 0)
            sstore(slot1, 0)
            sstore(slot2, 0)
            sstore(slot3, 0)
            sstore(slot4, 0)
        }
    }
}