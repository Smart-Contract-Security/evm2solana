// SPDX-License-Identifier: GPL-3.0
pragma solidity 0.8.26;

import {ConstantLib} from "./ConstantLib.sol";

/// @title DepositDataLib - SSZ deposit data root computation utilities
/// @notice Pure functions for computing Beacon Chain deposit data Merkle roots
///         following the SSZ (Simple Serialize) specification.
library DepositDataLib {
    /// @dev Upper-128-bit mask: keeps pubkey[32:48], zeroes padding bytes.
    bytes32 private constant UPPER_128_MASK =
        0xFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFF00000000000000000000000000000000;

    /// @notice Compute the deposit data root for a topUp (zero-signature) deposit
    function computeTopUpDepositDataRoot(
        bytes memory _pubkey,
        uint256 _amount,
        bytes32 _wc
    ) internal pure returns (bytes32 result) {
        bytes32 pubkeyRoot = computePubkeyRoot(_pubkey);
        bytes32 amountRoot = toLittleEndian64(uint64(_amount / 1 gwei));
        bytes32 zsr = ConstantLib.ZERO_SIGNATURE_ROOT;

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
        assembly {
            word0 := mload(add(_pubkey, 0x20))
            word1 := and(mload(add(_pubkey, 0x40)), UPPER_128_MASK)
        }
        result = sha256(abi.encodePacked(word0, word1));
    }

    /// @notice Compute the SSZ hash tree root of a 96-byte BLS signature
    function computeSignatureRoot(bytes memory _signature) internal pure returns (bytes32 result) {
        bytes32 hash1;
        bytes32 hash2;
        assembly {
            let sigData := add(_signature, 0x20)
            // We cannot call precompiles in Solang, so we extract parts
            // and use Solidity-level sha256 below.
            // Store intermediate values via return trick is not possible,
            // so we just read words.
        }

        // Extract first 64 bytes
        bytes memory part1 = new bytes(64);
        for (uint256 i = 0; i < 64; i++) {
            part1[i] = _signature[i];
        }
        hash1 = sha256(part1);

        // Extract last 32 bytes and pad with 32 zero bytes
        bytes memory part2 = new bytes(64);
        for (uint256 i = 0; i < 32; i++) {
            part2[i] = _signature[64 + i];
        }
        // remaining 32 bytes are already zero from `new bytes(64)`
        hash2 = sha256(part2);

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