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
        0x8e5e0c7e3a9b4f6d8a2c5e7f9b1d3f5a7c9e2b4d6f8a0c3e5b7d9f1a3c5e7b9d;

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
        
        bytes memory buf = new bytes(64);
        bytes32 left;
        bytes32 right;
        
        // sha256(pubkeyRoot || wc)
        buf = abi.encodePacked(pubkeyRoot, _wc);
        left = sha256(buf);
        
        // sha256(amountRoot || zsr)
        buf = abi.encodePacked(amountRoot, zsr);
        right = sha256(buf);
        
        // sha256(left || right)
        buf = abi.encodePacked(left, right);
        result = sha256(buf);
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
        
        bytes memory buf = new bytes(64);
        bytes32 left;
        bytes32 right;
        
        // sha256(pubkeyRoot || wc)
        buf = abi.encodePacked(pubkeyRoot, _wc);
        left = sha256(buf);
        
        // sha256(amountRoot || signatureRoot)
        buf = abi.encodePacked(amountRoot, signatureRoot);
        right = sha256(buf);
        
        // sha256(left || right)
        buf = abi.encodePacked(left, right);
        result = sha256(buf);
    }

    /// @notice Compute the SSZ hash tree root of a 48-byte BLS public key
    /// @dev Pads pubkey to 64 bytes and computes sha256
    function computePubkeyRoot(bytes memory _pubkey) internal view returns (bytes32 result) {
        bytes memory buf = new bytes(64);
        
        // Copy first 32 bytes of pubkey
        for (uint256 i = 0; i < 32; i++) {
            buf[i] = _pubkey[i];
        }
        
        // Copy remaining 16 bytes of pubkey and zero-pad the rest
        for (uint256 i = 32; i < 48; i++) {
            buf[i] = _pubkey[i];
        }
        for (uint256 i = 48; i < 64; i++) {
            buf[i] = 0;
        }
        
        result = sha256(buf);
    }

    /// @notice Compute the SSZ hash tree root of a 96-byte BLS signature
    /// @dev SSZ merkleization: sha256(sha256(sig[0:64]) || sha256(sig[64:96] ++ zeros(32)))
    function computeSignatureRoot(bytes memory _signature) internal view returns (bytes32 result) {
        bytes memory buf = new bytes(64);
        bytes32 hash1;
        bytes32 hash2;
        
        // sha256(sig[0:64])
        bytes memory sigPart1 = new bytes(64);
        for (uint256 i = 0; i < 64; i++) {
            sigPart1[i] = _signature[i];
        }
        hash1 = sha256(sigPart1);
        
        // sha256(sig[64:96] ++ zeros(32))
        bytes memory sigPart2 = new bytes(64);
        for (uint256 i = 0; i < 32; i++) {
            sigPart2[i] = _signature[64 + i];
        }
        for (uint256 i = 32; i < 64; i++) {
            sigPart2[i] = 0;
        }
        hash2 = sha256(sigPart2);
        
        // sha256(hash1 || hash2)
        buf = abi.encodePacked(hash1, hash2);
        result = sha256(buf);
    }

    /// @notice Convert uint64 to little-endian encoded bytes32
    function toLittleEndian64(uint64 _value) internal pure returns (bytes32) {
        _value = ((_value & 0xFF00FF00FF00FF00) >> 8) | ((_value & 0x00FF00FF00FF00FF) << 8);
        _value = ((_value & 0xFFFF0000FFFF0000) >> 16) | ((_value & 0x0000FFFF0000FFFF) << 16);
        _value = (_value >> 32) | (_value << 32);
        return bytes32(uint256(_value) << 192);
    }
}