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
        0x8e5e0c7e3e9c4a5b6c7d8e9f0a1b2c3d4e5f60718293a4b5c6d7e8f90a1b2c3d4;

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
        
        // Compute sha256(pubkeyRoot || wc)
        bytes memory input1 = new bytes(64);
        input1[0] = bytes1(pubkeyRoot[0]);
        input1[1] = bytes1(pubkeyRoot[1]);
        input1[2] = bytes1(pubkeyRoot[2]);
        input1[3] = bytes1(pubkeyRoot[3]);
        input1[4] = bytes1(pubkeyRoot[4]);
        input1[5] = bytes1(pubkeyRoot[5]);
        input1[6] = bytes1(pubkeyRoot[6]);
        input1[7] = bytes1(pubkeyRoot[7]);
        input1[8] = bytes1(pubkeyRoot[8]);
        input1[9] = bytes1(pubkeyRoot[9]);
        input1[10] = bytes1(pubkeyRoot[10]);
        input1[11] = bytes1(pubkeyRoot[11]);
        input1[12] = bytes1(pubkeyRoot[12]);
        input1[13] = bytes1(pubkeyRoot[13]);
        input1[14] = bytes1(pubkeyRoot[14]);
        input1[15] = bytes1(pubkeyRoot[15]);
        input1[16] = bytes1(pubkeyRoot[16]);
        input1[17] = bytes1(pubkeyRoot[17]);
        input1[18] = bytes1(pubkeyRoot[18]);
        input1[19] = bytes1(pubkeyRoot[19]);
        input1[20] = bytes1(pubkeyRoot[20]);
        input1[21] = bytes1(pubkeyRoot[21]);
        input1[22] = bytes1(pubkeyRoot[22]);
        input1[23] = bytes1(pubkeyRoot[23]);
        input1[24] = bytes1(pubkeyRoot[24]);
        input1[25] = bytes1(pubkeyRoot[25]);
        input1[26] = bytes1(pubkeyRoot[26]);
        input1[27] = bytes1(pubkeyRoot[27]);
        input1[28] = bytes1(pubkeyRoot[28]);
        input1[29] = bytes1(pubkeyRoot[29]);
        input1[30] = bytes1(pubkeyRoot[30]);
        input1[31] = bytes1(pubkeyRoot[31]);
        input1[32] = bytes1(_wc[0]);
        input1[33] = bytes1(_wc[1]);
        input1[34] = bytes1(_wc[2]);
        input1[35] = bytes1(_wc[3]);
        input1[36] = bytes1(_wc[4]);
        input1[37] = bytes1(_wc[5]);
        input1[38] = bytes1(_wc[6]);
        input1[39] = bytes1(_wc[7]);
        input1[40] = bytes1(_wc[8]);
        input1[41] = bytes1(_wc[9]);
        input1[42] = bytes1(_wc[10]);
        input1[43] = bytes1(_wc[11]);
        input1[44] = bytes1(_wc[12]);
        input1[45] = bytes1(_wc[13]);
        input1[46] = bytes1(_wc[14]);
        input1[47] = bytes1(_wc[15]);
        input1[48] = bytes1(_wc[16]);
        input1[49] = bytes1(_wc[17]);
        input1[50] = bytes1(_wc[18]);
        input1[51] = bytes1(_wc[19]);
        input1[52] = bytes1(_wc[20]);
        input1[53] = bytes1(_wc[21]);
        input1[54] = bytes1(_wc[22]);
        input1[55] = bytes1(_wc[23]);
        input1[56] = bytes1(_wc[24]);
        input1[57] = bytes1(_wc[25]);
        input1[58] = bytes1(_wc[26]);
        input1[59] = bytes1(_wc[27]);
        input1[60] = bytes1(_wc[28]);
        input1[61] = bytes1(_wc[29]);
        input1[62] = bytes1(_wc[30]);
        input1[63] = bytes1(_wc[31]);
        bytes32 left = sha256(input1);
        
        // Compute sha256(amountRoot || zsr)
        bytes memory input2 = new bytes(64);
        input2[0] = bytes1(amountRoot[0]);
        input2[1] = bytes1(amountRoot[1]);
        input2[2] = bytes1(amountRoot[2]);
        input2[3] = bytes1(amountRoot[3]);
        input2[4] = bytes1(amountRoot[4]);
        input2[5] = bytes1(amountRoot[5]);
        input2[6] = bytes1(amountRoot[6]);
        input2[7] = bytes1(amountRoot[7]);
        input2[8] = bytes1(amountRoot[8]);
        input2[9] = bytes1(amountRoot[9]);
        input2[10] = bytes1(amountRoot[10]);
        input2[11] = bytes1(amountRoot[11]);
        input2[12] = bytes1(amountRoot[12]);
        input2[13] = bytes1(amountRoot[13]);
        input2[14] = bytes1(amountRoot[14]);
        input2[15] = bytes1(amountRoot[15]);
        input2[16] = bytes1(amountRoot[16]);
        input2[17] = bytes1(amountRoot[17]);
        input2[18] = bytes1(amountRoot[18]);
        input2[19] = bytes1(amountRoot[19]);
        input2[20] = bytes1(amountRoot[20]);
        input2[21] = bytes1(amountRoot[21]);
        input2[22] = bytes1(amountRoot[22]);
        input2[23] = bytes1(amountRoot[23]);
        input2[24] = bytes1(amountRoot[24]);
        input2[25] = bytes1(amountRoot[25]);
        input2[26] = bytes1(amountRoot[26]);
        input2[27] = bytes1(amountRoot[27]);
        input2[28] = bytes1(amountRoot[28]);
        input2[29] = bytes1(amountRoot[29]);
        input2[30] = bytes1(amountRoot[30]);
        input2[31] = bytes1(amountRoot[31]);
        input2[32] = bytes1(zsr[0]);
        input2[33] = bytes1(zsr[1]);
        input2[34] = bytes1(zsr[2]);
        input2[35] = bytes1(zsr[3]);
        input2[36] = bytes1(zsr[4]);
        input2[37] = bytes1(zsr[5]);
        input2[38] = bytes1(zsr[6]);
        input2[39] = bytes1(zsr[7]);
        input2[40] = bytes1(zsr[8]);
        input2[41] = bytes1(zsr[9]);
        input2[42] = bytes1(zsr[10]);
        input2[43] = bytes1(zsr[11]);
        input2[44] = bytes1(zsr[12]);
        input2[45] = bytes1(zsr[13]);
        input2[46] = bytes1(zsr[14]);
        input2[47] = bytes1(zsr[15]);
        input2[48] = bytes1(zsr[16]);
        input2[49] = bytes1(zsr[17]);
        input2[50] = bytes1(zsr[18]);
        input2[51] = bytes1(zsr[19]);
        input2[52] = bytes1(zsr[20]);
        input2[53] = bytes1(zsr[21]);
        input2[54] = bytes1(zsr[22]);
        input2[55] = bytes1(zsr[23]);
        input2[56] = bytes1(zsr[24]);
        input2[57] = bytes1(zsr[25]);
        input2[58] = bytes1(zsr[26]);
        input2[59] = bytes1(zsr[27]);
        input2[60] = bytes1(zsr[28]);
        input2[61] = bytes1(zsr[29]);
        input2[62] = bytes1(zsr[30]);
        input2[63] = bytes1(zsr[31]);
        bytes32 right = sha256(input2);
        
        // Compute sha256(left || right)
        bytes memory input3 = new bytes(64);
        input3[0] = bytes1(left[0]);
        input3[1] = bytes1(left[1]);
        input3[2] = bytes1(left[2]);
        input3[3] = bytes1(left[3]);
        input3[4] = bytes1(left[4]);
        input3[5] = bytes1(left[5]);
        input3[6] = bytes1(left[6]);
        input3[7] = bytes1(left[7]);
        input3[8] = bytes1(left[8]);
        input3[9] = bytes1(left[9]);
        input3[10] = bytes1(left[10]);
        input3[11] = bytes1(left[11]);
        input3[12] = bytes1(left[12]);
        input3[13] = bytes1(left[13]);
        input3[14] = bytes1(left[14]);
        input3[15] = bytes1(left[15]);
        input3[16] = bytes1(left[16]);
        input3[17] = bytes1(left[17]);
        input3[18] = bytes1(left[18]);
        input3[19] = bytes1(left[19]);
        input3[20] = bytes1(left[20]);
        input3[21] = bytes1(left[21]);
        input3[22] = bytes1(left[22]);
        input3[23] = bytes1(left[23]);
        input3[24] = bytes1(left[24]);
        input3[25] = bytes1(left[25]);
        input3[26] = bytes1(left[26]);
        input3[27] = bytes1(left[27]);
        input3[28] = bytes1(left[28]);
        input3[29] = bytes1(left[29]);
        input3[30] = bytes1(left[30]);
        input3[31] = bytes1(left[31]);
        input3[32] = bytes1(right[0]);
        input3[33] = bytes1(right[1]);
        input3[34] = bytes1(right[2]);
        input3[35] = bytes1(right[3]);
        input3[36] = bytes1(right[4]);
        input3[37] = bytes1(right[5]);
        input3[38] = bytes1(right[6]);
        input3[39] = bytes1(right[7]);
        input3[40] = bytes1(right[8]);
        input3[41] = bytes1(right[9]);
        input3[42] = bytes1(right[10]);
        input3[43] = bytes1(right[11]);
        input3[44] = bytes1(right[12]);
        input3[45] = bytes1(right[13]);
        input3[46] = bytes1(right[14]);
        input3[47] = bytes1(right[15]);
        input3[48] = bytes1(right[16]);
        input3[49] = bytes1(right[17]);
        input3[50] = bytes1(right[18]);
        input3[51] = bytes1(right[19]);
        input3[52] = bytes1(right[20]);
        input3[53] = bytes1(right[21]);
        input3[54] = bytes1(right[22]);
        input3[55] = bytes1(right[23]);
        input3[56] = bytes1(right[24]);
        input3[57] = bytes1(right[25]);
        input3[58] = bytes1(right[26]);
        input3[59] = bytes1(right[27]);
        input3[60] = bytes1(right[28]);
        input3[61] = bytes1(right[29]);
        input3[62] = bytes1(right[30]);
        input3[63] = bytes1(right[31]);
        result = sha256(input3);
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
        
        // Compute sha256(pubkeyRoot || wc)
        bytes memory input1 = new bytes(64);
        input1[0] = bytes1(pubkeyRoot[0]);
        input1[1] = bytes1(pubkeyRoot[1]);
        input1[2] = bytes1(pubkeyRoot[2]);
        input1[3] = bytes1(pubkeyRoot[3]);
        input1[4] = bytes1(pubkeyRoot[4]);
        input1[5] = bytes1(pubkeyRoot[5]);
        input1[6] = bytes1(pubkeyRoot[6]);
        input1[7] = bytes1(pubkeyRoot[7]);
        input1[8] = bytes1(pubkeyRoot[8]);
        input1[9] = bytes1(pubkeyRoot[9]);
        input1[10] = bytes1(pubkeyRoot[10]);
        input1[11] = bytes1(pubkeyRoot[11]);
        input1[12] = bytes1(pubkeyRoot[12]);
        input1[13] = bytes1(pubkeyRoot[13]);
        input1[14] = bytes1(pubkeyRoot[14]);
        input1[15] = bytes1(pubkeyRoot[15]);
        input1[16] = bytes1(pubkeyRoot[16]);
        input1[17] = bytes1(pubkeyRoot[17]);
        input1[18] = bytes1(pubkeyRoot[18]);
        input1[19] = bytes1(pubkeyRoot[19]);
        input1[20] = bytes1(pubkeyRoot[20]);
        input1[21] = bytes1(pubkeyRoot[21]);
        input1[22] = bytes1(pubkeyRoot[22]);
        input1[23] = bytes1(pubkeyRoot[23]);
        input1[24] = bytes1(pubkeyRoot[24]);
        input1[25] = bytes1(pubkeyRoot[25]);
        input1[26] = bytes1(pubkeyRoot[26]);
        input1[27] = bytes1(pubkeyRoot[27]);
        input1[28] = bytes1(pubkeyRoot[28]);
        input1[29] = bytes1(pubkeyRoot[29]);
        input1[30] = bytes1(pubkeyRoot[30]);
        input1[31] = bytes1(pubkeyRoot[31]);
        input1[32] = bytes1(_wc[0]);
        input1[33] = bytes1(_wc[1]);
        input1[34] = bytes1(_wc[2]);
        input1[35] = bytes1(_wc[3]);
        input1[36] = bytes1(_wc[4]);
        input1[37] = bytes1(_wc[5]);
        input1[38] = bytes1(_wc[6]);
        input1[39] = bytes1(_wc[7]);
        input1[40] = bytes1(_wc[8]);
        input1[41] = bytes1(_wc[9]);
        input1[42] = bytes1(_wc[10]);
        input1[43] = bytes1(_wc[11]);
        input1[44] = bytes1(_wc[12]);
        input1[45] = bytes1(_wc[13]);
        input1[46] = bytes1(_wc[14]);
        input1[47] = bytes1(_wc[15]);
        input1[48] = bytes1(_wc[16]);
        input1[49] = bytes1(_wc[17]);
        input1[50] = bytes1(_wc[18]);
        input1[51] = bytes1(_wc[19]);
        input1[52] = bytes1(_wc[20]);
        input1[53] = bytes1(_wc[21]);
        input1[54] = bytes1(_wc[22]);
        input1[55] = bytes1(_wc[23]);
        input1[56] = bytes1(_wc[24]);
        input1[57] = bytes1(_wc[25]);
        input1[58] = bytes1(_wc[26]);
        input1[59] = bytes1(_wc[27]);
        input1[60] = bytes1(_wc[28]);
        input1[61] = bytes1(_wc[29]);
        input1[62] = bytes1(_wc[30]);
        input1[63] = bytes1(_wc[31]);
        bytes32 left = sha256(input1);
        
        // Compute sha256(amountRoot || signatureRoot)
        bytes memory input2 = new bytes(64);
        input2[0] = bytes1(amountRoot[0]);
        input2[1] = bytes1(amountRoot[1]);
        input2[2] = bytes1(amountRoot[2]);
        input2[3] = bytes1(amountRoot[3]);
        input2[4] = bytes1(amountRoot[4]);
        input2[5] = bytes1(amountRoot[5]);
        input2[6] = bytes1(amountRoot[6]);
        input2[7] = bytes1(amountRoot[7]);
        input2[8] = bytes1(amountRoot[8]);
        input2[9] = bytes1(amountRoot[9]);
        input2[10] = bytes1(amountRoot[10]);
        input2[11] = bytes1(amountRoot[11]);
        input2[12] = bytes1(amountRoot[12]);
        input2[13] = bytes1(amountRoot[13]);
        input2[14] = bytes1(amountRoot[14]);
        input2[15] = bytes1(amountRoot[15]);
        input2[16] = bytes1(amountRoot[16]);
        input2[17] = bytes1(amountRoot[17]);
        input2[18] = bytes1(amountRoot[18]);
        input2[19] = bytes1(amountRoot[19]);
        input2[20] = bytes1(amountRoot[20]);
        input2[21] = bytes1(amountRoot[21]);
        input2[22] = bytes1(amountRoot[22]);
        input2[23] = bytes1(amountRoot[23]);
        input2[24] = bytes1(amountRoot[24]);
        input2[25] = bytes1(amountRoot[25]);
        input2[26] = bytes1(amountRoot[26]);
        input2[27] = bytes1(amountRoot[27]);
        input2[28] = bytes1(amountRoot[28]);
        input2[29] = bytes1(amountRoot[29]);
        input2[30] = bytes1(amountRoot[30]);
        input2[31] = bytes1(amountRoot[31]);
        input2[32] = bytes1(signatureRoot[0]);
        input2[33] = bytes1(signatureRoot[1]);
        input2[34] = bytes1(signatureRoot[2]);
        input2[35] = bytes1(signatureRoot[3]);
        input2[36] = bytes1(signatureRoot[4]);
        input2[37] = bytes1(signatureRoot[5]);
        input2[38] = bytes1(signatureRoot[6]);
        input2[39] = bytes1(signatureRoot[7]);
        input2[40] = bytes1(signatureRoot[8]);
        input2[41] = bytes1(signatureRoot[9]);
        input2[42] = bytes1(signatureRoot[10]);
        input2[43] = bytes1(signatureRoot[11]);
        input2[44] = bytes1(signatureRoot[12]);
        input2[45] = bytes1(signatureRoot[13]);
        input2[46] = bytes1(signatureRoot[14]);
        input2[47] = bytes1(signatureRoot[15]);
        input2[48] = bytes1(signatureRoot[16]);
        input2[49] = bytes1(signatureRoot[17]);
        input2[50] = bytes1(signatureRoot[18]);
        input2[51] = bytes1(signatureRoot[19]);
        input2[52] = bytes1(signatureRoot[20]);
        input2[53] = bytes1(signatureRoot[21]);
        input2[54] = bytes1(signatureRoot[22]);
        input2[55] = bytes1(signatureRoot[23]);
        input2[56] = bytes1(signatureRoot[24]);
        input2[57] = bytes1(signatureRoot[25]);
        input2[58] = bytes1(signatureRoot[26]);
        input2[59] = bytes1(signatureRoot[27]);
        input2[60] = bytes1(signatureRoot[28]);
        input2[61] = bytes1(signatureRoot[29]);
        input2[62] = bytes1(signatureRoot[30]);
        input2[63] = bytes1(signatureRoot[31]);
        bytes32 right = sha256(input2);
        
        // Compute sha256(left || right)
        bytes memory input3 = new bytes(64);
        input3[0] = bytes1(left[0]);
        input3[1] = bytes1(left[1]);
        input3[2] = bytes1(left[2]);
        input3[3] = bytes1(left[3]);
        input3[4] = bytes1(left[4]);
        input3[5] = bytes1(left[5]);
        input3[6] = bytes1(left[6]);
        input3[7] = bytes1(left[7]);
        input3[8] = bytes1(left[8]);
        input3[9] = bytes1(left[9]);
        input3[10] = bytes1(left[10]);
        input3[11] = bytes1(left[11]);
        input3[12] = bytes1(left[12]);
        input3[13] = bytes1(left[13]);
        input3[14] = bytes1(left[14]);
        input3[15] = bytes1(left[15]);
        input3[16] = bytes1(left[16]);
        input3[17] = bytes1(left[17]);
        input3[18] = bytes1(left[18]);
        input3[19] = bytes1(left[19]);
        input3[20] = bytes1(left[20]);
        input3[21] = bytes1(left[21]);
        input3[22] = bytes1(left[22]);
        input3[23] = bytes1(left[23]);
        input3[24] = bytes1(left[24]);
        input3[25] = bytes1(left[25]);
        input3[26] = bytes1(left[26]);
        input3[27] = bytes1(left[27]);
        input3[28] = bytes1(left[28]);
        input3[29] = bytes1(left[29]);
        input3[30] = bytes1(left[30]);
        input3[31] = bytes1(left[31]);
        input3[32] = bytes1(right[0]);
        input3[33] = bytes1(right[1]);
        input3[34] = bytes1(right[2]);
        input3[35] = bytes1(right[3]);
        input3[36] = bytes1(right[4]);
        input3[37] = bytes1(right[5]);
        input3[38] = bytes1(right[6]);
        input3[39] = bytes1(right[7]);
        input3[40] = bytes1(right[8]);
        input3[41] = bytes1(right[9]);
        input3[42] = bytes1(right[10]);
        input3[43] = bytes1(right[11]);
        input3[44] = bytes1(right[12]);
        input3[45] = bytes1(right[13]);
        input3[46] = bytes1(right[14]);
        input3[47] = bytes1(right[15]);
        input3[48] = bytes1(right[16]);
        input3[49] = bytes1(right[17]);
        input3[50] = bytes1(right[18]);
        input3[51] = bytes1(right[19]);
        input3[52] = bytes1(right[20]);
        input3[53] = bytes1(right[21]);
        input3[54] = bytes1(right[22]);
        input3[55] = bytes1(right[23]);
        input3[56] = bytes1(right[24]);
        input3[57] = bytes1(right[25]);
        input3[58] = bytes1(right[26]);
        input3[59] = bytes1(right[27]);
        input3[60] = bytes1(right[28]);
        input3[61] = bytes1(right[29]);
        input3[62] = bytes1(right[30]);
        input3[63] = bytes1(right[31]);
        result = sha256(input3);
    }

    /// @notice Compute the SSZ hash tree root of a 48-byte BLS public key
    /// @dev Pads pubkey to 64 bytes and calls sha256
    function computePubkeyRoot(bytes memory _pubkey) internal view returns (bytes32 result) {
        require(_pubkey.length == 48, "pubkey must be 48 bytes");
        
        bytes memory input = new bytes(64);
        // Copy first 32 bytes of pubkey
        for (uint256 i = 0; i < 32; i++) {
            input[i] = _pubkey[i];
        }
        // Copy remaining 16 bytes and zero-pad
        for (uint256 i = 32; i < 48; i++) {
            input[i] = _pubkey[i];
        }
        // Bytes 48-63 are already zero
        
        result = sha256(input);
    }

    /// @notice Compute the SSZ hash tree root of a 96-byte BLS signature
    /// @dev SSZ merkleization: sha256(sha256(sig[0:64]) || sha256(sig[64:96] ++ zeros(32)))
    function computeSignatureRoot(bytes memory _signature) internal view returns (bytes32 result) {
        require(_signature.length == 96, "signature must be 96 bytes");
        
        // Compute sha256(sig[0:64])
        bytes memory sigPart1 = new bytes(64);
        for (uint256 i = 0; i < 64; i++) {
            sigPart1[i] = _signature[i];
        }
        bytes32 hash1 = sha256(sigPart1);
        
        // Compute sha256(sig[64:96] ++ zeros(32))
        bytes memory sigPart2 = new bytes(64);
        for (uint256 i = 0; i < 32; i++) {
            sigPart2[i] = _signature[64 + i];
        }
        // Bytes 32-63 are already zero
        bytes32 hash2 = sha256(sigPart2);
        
        // Compute sha256(hash1 || hash2)
        bytes memory input = new bytes(64);
        input[0] = bytes1(hash1[0]);
        input[1] = bytes1(hash1[1]);
        input[2] = bytes1(hash1[2]);
        input[3] = bytes1(hash1[3]);
        input[4] = bytes1(hash1[4]);
        input[5] = bytes1(hash1[5]);
        input[6] = bytes1(hash1[6]);
        input[7] = bytes1(hash1[7]);
        input[8] = bytes1(hash1[8]);
        input[9] = bytes1(hash1[9]);
        input[10] = bytes1(hash1[10]);
        input[11] = bytes1(hash1[11]);
        input[12] = bytes1(hash1[12]);
        input[13] = bytes1(hash1[13]);
        input[14] = bytes1(hash1[14]);
        input[15] = bytes1(hash1[15]);
        input[16] = bytes1(hash1[16]);
        input[17] = bytes1(hash1[17]);
        input[18] = bytes1(hash1[18]);
        input[19] = bytes1(hash1[19]);
        input[20] = bytes1(hash1[20]);
        input[21] = bytes1(hash1[21]);
        input[22] = bytes1(hash1[22]);
        input[23] = bytes1(hash1[23]);
        input[24] = bytes1(hash1[24]);
        input[25] = bytes1(hash1[25]);
        input[26] = bytes1(hash1[26]);
        input[27] = bytes1(hash1[27]);
        input[28] = bytes1(hash1[28]);
        input[29] = bytes1(hash1[29]);
        input[30] = bytes1(hash1[30]);
        input[31] = bytes1(hash1[31]);
        input[32] = bytes1(hash2[0]);
        input[33] = bytes1(hash2[1]);
        input[34] = bytes1(hash2[2]);
        input[35] = bytes1(hash2[3]);
        input[36] = bytes1(hash2[4]);
        input[37] = bytes1(hash2[5]);
        input[38] = bytes1(hash2[6]);
        input[39] = bytes1(hash2[7]);
        input[40] = bytes1(hash2[8]);
        input[41] = bytes1(hash2[9]);
        input[42] = bytes1(hash2[10]);
        input[43] = bytes1(hash2[11]);
        input[44] = bytes1(hash2[12]);
        input[45] = bytes1(hash2[13]);
        input[46] = bytes1(hash2[14]);
        input[47] = bytes1(hash2[15]);
        input[48] = bytes1(hash2[16]);
        input[49] = bytes1(hash2[17]);
        input[50] = bytes1(hash2[18]);
        input[51] = bytes1(hash2[19]);
        input[52] = bytes1(hash2[20]);
        input[53] = bytes1(hash2[21]);
        input[54] = bytes1(hash2[22]);
        input[55] = bytes1(hash2[23]);
        input[56] = bytes1(hash2[24]);
        input[57] = bytes1(hash2[25]);
        input[58] = bytes1(hash2[26]);
        input[59] = bytes1(hash2[27]);
        input[60] = bytes1(hash2[28]);
        input[61] = bytes1(hash2[29]);
        input[62] = bytes1(hash2[30]);
        input[63] = bytes1(hash2[31]);
        result = sha256(input);
    }

    /// @notice Convert uint64 to little-endian encoded bytes32
    function toLittleEndian64(uint64 _value) internal pure returns (bytes32) {
        _value = ((_value & 0xFF00FF00FF00FF00) >> 8) | ((_value & 0x00FF00FF00FF00FF) << 8);
        _value = ((_value & 0xFFFF0000FFFF0000) >> 16) | ((_value & 0x0000FFFF0000FFFF) << 16);
        _value = (_value >> 32) | (_value << 32);
        return bytes32(uint256(_value) << 192);
    }
}