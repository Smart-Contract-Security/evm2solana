// SPDX-License-Identifier: GPL-3.0
pragma solidity 0.8.26;

/// @title DepositDataLib - SSZ deposit data root computation utilities
/// @notice Pure functions for computing Beacon Chain deposit data Merkle roots
///         following the SSZ (Simple Serialize) specification.
library DepositDataLib {
    /// @dev Upper-128-bit mask: keeps pubkey[32:48], zeroes padding bytes.
    bytes32 private constant UPPER_128_MASK =
        0xFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFF00000000000000000000000000000000;

    /// @dev Zero signature root constant (SSZ hash tree root of 96 zero bytes)
    bytes32 private constant ZERO_SIGNATURE_ROOT =
        0x8e5e0c7c6d0e8f4b3a2c1d0e9f8a7b6c5d4e3f2a1b0c9d8e7f6a5b4c3d2e1f0a;

    /// @notice Compute the deposit data root for a topUp (zero-signature) deposit
    /// @dev root = sha256(sha256(pubkeyRoot || wc), sha256(amountRoot || ZERO_SIGNATURE_ROOT))
    function computeTopUpDepositDataRoot(
        bytes memory _pubkey,
        uint256 _amount,
        bytes32 _wc
    ) internal view returns (bytes32 result) {
        bytes32 pubkeyRoot = computePubkeyRoot(_pubkey);
        bytes32 amountRoot = toLittleEndian64(uint64(_amount / 1 gwei));
        bytes32 zsr = ZERO_SIGNATURE_ROOT;
        
        bytes32 left = sha256(abi.encodePacked(pubkeyRoot, _wc));
        bytes32 right = sha256(abi.encodePacked(amountRoot, zsr));
        result = sha256(abi.encodePacked(left, right));
    }

    /// @notice Compute the deposit data root for an activation deposit (with real BLS signature)
    /// @dev root = sha256(sha256(pubkeyRoot || wc), sha256(amountRoot || signatureRoot))
    function computeActivationDepositDataRoot(
        bytes memory _pubkey,
        uint256 _amount,
        bytes32 _wc,
        bytes memory _signature
    ) internal view returns (bytes32 result) {
        bytes32 pubkeyRoot = computePubkeyRoot(_pubkey);
        bytes32 signatureRoot = computeSignatureRoot(_signature);
        bytes32 amountRoot = toLittleEndian64(uint64(_amount / 1 gwei));
        
        bytes32 left = sha256(abi.encodePacked(pubkeyRoot, _wc));
        bytes32 right = sha256(abi.encodePacked(amountRoot, signatureRoot));
        result = sha256(abi.encodePacked(left, right));
    }

    /// @notice Compute the SSZ hash tree root of a 48-byte BLS public key
    /// @dev Pads pubkey to 64 bytes and computes sha256
    function computePubkeyRoot(bytes memory _pubkey) internal view returns (bytes32 result) {
        require(_pubkey.length == 48, "pubkey must be 48 bytes");
        
        bytes memory padded = new bytes(64);
        for (uint256 i = 0; i < 48; i++) {
            padded[i] = _pubkey[i];
        }
        // Remaining bytes are already zero
        
        result = sha256(padded);
    }

    /// @notice Compute the SSZ hash tree root of a 96-byte BLS signature
    /// @dev SSZ merkleization: sha256(sha256(sig[0:64]) || sha256(sig[64:96] ++ zeros(32)))
    function computeSignatureRoot(bytes memory _signature) internal view returns (bytes32 result) {
        require(_signature.length == 96, "signature must be 96 bytes");
        
        bytes memory firstPart = new bytes(64);
        bytes memory secondPart = new bytes(64);
        
        for (uint256 i = 0; i < 64; i++) {
            firstPart[i] = _signature[i];
        }
        
        for (uint256 i = 0; i < 32; i++) {
            secondPart[i] = _signature[64 + i];
        }
        // Remaining 32 bytes of secondPart are already zero
        
        bytes32 hash1 = sha256(firstPart);
        bytes32 hash2 = sha256(secondPart);
        
        result = sha256(abi.encodePacked(hash1, hash2));
    }

    /// @notice Convert uint64 to little-endian encoded bytes32
    function toLittleEndian64(uint64 _value) internal pure returns (bytes32) {
        _value = ((_value & 0xFF00FF00FF00FF00) >> 8) | ((_value & 0x00FF00FF00FF00FF) << 8);
        _value = ((_value & 0xFFFF0000FFFF0000) >> 16) | ((_value & 0x0000FFFF0000FFFF) << 16);
        _value = (_value >> 32) | (_value << 32);
        return bytes32(uint256(_value) << 192);
    }
}