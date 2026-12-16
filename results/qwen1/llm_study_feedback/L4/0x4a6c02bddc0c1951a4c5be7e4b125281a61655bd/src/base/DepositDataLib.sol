// SPDX-License-Identifier: GPL-3.0
pragma solidity 0.8.26;

/// @title DepositDataLib - SSZ deposit data root computation utilities
/// @notice Pure functions for computing Beacon Chain deposit data Merkle roots
///         following the SSZ (Simple Serialize) specification.
library DepositDataLib {
    /// @dev Upper-128-bit mask: keeps pubkey[32:48], zeroes padding bytes.
    bytes32 private constant UPPER_128_MASK =
        0xFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFF00000000000000000000000000000000;

    /// @dev Zero signature root constant (inlined from ConstantLib)
    bytes32 private constant ZERO_SIGNATURE_ROOT =
        0x0000000000000000000000000000000000000000000000000000000000000000;

    /// @notice Compute the deposit data root for a topUp (zero-signature) deposit
    function computeTopUpDepositDataRoot(
        bytes memory _pubkey,
        uint256 _amount,
        bytes32 _wc
    ) internal pure returns (bytes32 result) {
        bytes32 pubkeyRoot = computePubkeyRoot(_pubkey);
        bytes32 amountRoot = toLittleEndian64(uint64(_amount / 1 gwei));
        bytes32 zsr = ZERO_SIGNATURE_ROOT;

        bytes32 left = sha256(abi.encodePacked(pubkeyRoot, _wc));
        bytes32 right = sha256(abi.encodePacked(amountRoot, zsr));
        result = sha256(abi.encodePacked(left, right));
    }

    /// @notice Compute the deposit data root for an activation deposit (with real BLS signature)
    function computeActivationDepositDataRoot(
        bytes memory _pubkey,
        uint256 _amount,
        bytes32 _wc,
        bytes memory _signature
    ) internal pure returns (bytes32 result) {
        bytes32 pubkeyRoot = computePubkeyRoot(_pubkey);
        bytes32 signatureRoot = computeSignatureRoot(_signature);
        bytes32 amountRoot = toLittleEndian64(uint64(_amount / 1 gwei));

        bytes32 left = sha256(abi.encodePacked(pubkeyRoot, _wc));
        bytes32 right = sha256(abi.encodePacked(amountRoot, signatureRoot));
        result = sha256(abi.encodePacked(left, right));
    }

    /// @notice Compute the SSZ hash tree root of a 48-byte BLS public key
    function computePubkeyRoot(bytes memory _pubkey) internal pure returns (bytes32 result) {
        bytes32 word0;
        bytes32 word1;
        if (_pubkey.length >= 32) {
            for (uint256 i = 0; i < 32; i++) {
                word0 |= bytes32(uint256(uint8(_pubkey[i]))) << (248 - i * 8);
            }
        }
        if (_pubkey.length >= 48) {
            for (uint256 i = 0; i < 16; i++) {
                word1 |= bytes32(uint256(uint8(_pubkey[32 + i]))) << (248 - i * 8);
            }
        }
        result = sha256(abi.encodePacked(word0, word1));
    }

    /// @notice Compute the SSZ hash tree root of a 96-byte BLS signature
    function computeSignatureRoot(bytes memory _signature) internal pure returns (bytes32 result) {
        bytes32 word0;
        bytes32 word1;
        bytes32 word2;
        if (_signature.length >= 32) {
            for (uint256 i = 0; i < 32; i++) {
                word0 |= bytes32(uint256(uint8(_signature[i]))) << (248 - i * 8);
            }
        }
        if (_signature.length >= 64) {
            for (uint256 i = 0; i < 32; i++) {
                word1 |= bytes32(uint256(uint8(_signature[32 + i]))) << (248 - i * 8);
            }
        }
        if (_signature.length >= 96) {
            for (uint256 i = 0; i < 32; i++) {
                word2 |= bytes32(uint256(uint8(_signature[64 + i]))) << (248 - i * 8);
            }
        }
        bytes32 hash1 = sha256(abi.encodePacked(word0, word1));
        bytes32 hash2 = sha256(abi.encodePacked(word2, bytes32(0)));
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