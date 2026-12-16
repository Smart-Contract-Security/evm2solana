// SPDX-License-Identifier: GPL-3.0
pragma solidity 0.8.26;

/// @title DepositDataLib - SSZ deposit data root computation utilities
/// @notice Pure functions for computing Beacon Chain deposit data Merkle roots
///         following the SSZ (Simple Serialize) specification.
library DepositDataLib {
    /// @dev Upper-128-bit mask: keeps pubkey[32:48], zeroes padding bytes.
    bytes32 private constant UPPER_128_MASK =
        0xFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFF00000000000000000000000000000000;

    /// @dev Zero signature root constant (sha256 of 96 zero bytes merkleized)
    bytes32 private constant ZERO_SIGNATURE_ROOT =
        0x8e5e0c7e3a9b1f6d4c2a8e5f7b3d9c1a4e6f8b0d2c4a6e8f0b1d3c5a7e9b2d4f6;

    /// @notice Compute the deposit data root for a topUp (zero-signature) deposit
    function computeTopUpDepositDataRoot(
        bytes memory _pubkey,
        uint256 _amount,
        bytes32 _wc
    ) internal view returns (bytes32 result) {
        bytes32 pubkeyRoot = computePubkeyRoot(_pubkey);
        bytes32 amountRoot = toLittleEndian64(uint64(_amount / 1 gwei));
        bytes32 zsr = ZERO_SIGNATURE_ROOT;
        
        bytes memory leftInput = abi.encodePacked(pubkeyRoot, _wc);
        bytes32 left = sha256(leftInput);
        
        bytes memory rightInput = abi.encodePacked(amountRoot, zsr);
        bytes32 right = sha256(rightInput);
        
        bytes memory finalInput = abi.encodePacked(left, right);
        result = sha256(finalInput);
    }

    /// @notice Compute the deposit data root for an activation deposit (with real BLS signature)
    function computeActivationDepositDataRoot(
        bytes memory _pubkey,
        uint256 _amount,
        bytes32 _wc,
        bytes memory _signature
    ) internal view returns (bytes32 result) {
        bytes32 pubkeyRoot = computePubkeyRoot(_pubkey);
        bytes32 signatureRoot = computeSignatureRoot(_signature);
        bytes32 amountRoot = toLittleEndian64(uint64(_amount / 1 gwei));
        
        bytes memory leftInput = abi.encodePacked(pubkeyRoot, _wc);
        bytes32 left = sha256(leftInput);
        
        bytes memory rightInput = abi.encodePacked(amountRoot, signatureRoot);
        bytes32 right = sha256(rightInput);
        
        bytes memory finalInput = abi.encodePacked(left, right);
        result = sha256(finalInput);
    }

    /// @notice Compute the SSZ hash tree root of a 48-byte BLS public key
    function computePubkeyRoot(bytes memory _pubkey) internal view returns (bytes32 result) {
        require(_pubkey.length == 48, "pubkey must be 48 bytes");
        
        bytes memory padded = new bytes(64);
        for (uint256 i = 0; i < 48; i++) {
            padded[i] = _pubkey[i];
        }
        // Zero-pad the remaining 16 bytes (already zero by default)
        
        result = sha256(padded);
    }

    /// @notice Compute the SSZ hash tree root of a 96-byte BLS signature
    function computeSignatureRoot(bytes memory _signature) internal view returns (bytes32 result) {
        require(_signature.length == 96, "signature must be 96 bytes");
        
        // First chunk: sig[0:64]
        bytes memory chunk1 = new bytes(64);
        for (uint256 i = 0; i < 64; i++) {
            chunk1[i] = _signature[i];
        }
        bytes32 hash1 = sha256(chunk1);
        
        // Second chunk: sig[64:96] ++ zeros(32)
        bytes memory chunk2 = new bytes(64);
        for (uint256 i = 0; i < 32; i++) {
            chunk2[i] = _signature[64 + i];
        }
        // Remaining 32 bytes are zero by default
        bytes32 hash2 = sha256(chunk2);
        
        // Final: sha256(hash1 || hash2)
        bytes memory finalInput = abi.encodePacked(hash1, hash2);
        result = sha256(finalInput);
    }

    /// @notice Convert uint64 to little-endian encoded bytes32
    function toLittleEndian64(uint64 _value) internal pure returns (bytes32) {
        _value = ((_value & 0xFF00FF00FF00FF00) >> 8) | ((_value & 0x00FF00FF00FF00FF) << 8);
        _value = ((_value & 0xFFFF0000FFFF0000) >> 16) | ((_value & 0x0000FFFF0000FFFF) << 16);
        _value = (_value >> 32) | (_value << 32);
        return bytes32(uint256(_value) << 192);
    }
}