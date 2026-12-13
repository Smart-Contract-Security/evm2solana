// SPDX-License-Identifier: MIT
// OpenZeppelin Contracts (last updated v5.6.0) (utils/cryptography/ECDSA.sol)

pragma solidity ^0.8.20;

/**
 * @dev Elliptic Curve Digital Signature Algorithm (ECDSA) operations.
 *
 * These functions can be used to verify that a message was signed by the holder
 * of the private keys of a given address.
 */
library ECDSA {
    enum RecoverError {
        NoError,
        InvalidSignature,
        InvalidSignatureLength,
        InvalidSignatureS
    }

    /**
     * @dev Returns the address that signed a hashed message (`hash`) with `signature` or an error. This will not
     * return address(0) without also returning an error description. Errors are documented using an enum (error type)
     * and a bytes32 providing additional information about the error.
     *
     * If no error is returned, then the address can be used for verification purposes.
     *
     * The `ecrecover` EVM precompile allows for malleable (non-unique) signatures:
     * this function rejects them by requiring the `s` value to be in the lower
     * half order, and the `v` value to be either 27 or 28.
     *
     * NOTE: This function only supports 65-byte signatures. ERC-2098 short signatures are rejected. This restriction
     * is DEPRECATED and will be removed in v6.0. Developers SHOULD NOT use signatures as unique identifiers; use hash
     * invalidation or nonces for replay protection.
     *
     * IMPORTANT: `hash` _must_ be the result of a hash operation for the
     * verification to be secure: it is possible to craft signatures that
     * recover to arbitrary addresses for non-hashed data. A safe way to ensure
     * this is by receiving a hash of the original message (which may otherwise
     * be too long), and then calling {MessageHashUtils-toEthSignedMessageHash} on it.
     *
     * Documentation for signature generation:
     *
     * - with https://web3js.readthedocs.io/en/v1.3.4/web3-eth-accounts.html#sign[Web3.js]
     * - with https://docs.ethers.io/v5/api/signer/#Signer-signMessage[ethers]
     */
    function tryRecover(
        bytes32 hash,
        bytes memory signature
    ) internal pure returns (address recovered, RecoverError err, bytes32 errArg) {
        if (signature.length == 65) {
            bytes32 r;
            bytes32 s;
            uint8 v;
            // Extract r, s, v from the signature bytes
            r = bytes32(uint256(uint8(signature[0]))) << 248;
            r |= bytes32(uint256(uint8(signature[1]))) << 240;
            r |= bytes32(uint256(uint8(signature[2]))) << 232;
            r |= bytes32(uint256(uint8(signature[3]))) << 224;
            r |= bytes32(uint256(uint8(signature[4]))) << 216;
            r |= bytes32(uint256(uint8(signature[5]))) << 208;
            r |= bytes32(uint256(uint8(signature[6]))) << 200;
            r |= bytes32(uint256(uint8(signature[7]))) << 192;
            r |= bytes32(uint256(uint8(signature[8]))) << 184;
            r |= bytes32(uint256(uint8(signature[9]))) << 176;
            r |= bytes32(uint256(uint8(signature[10]))) << 168;
            r |= bytes32(uint256(uint8(signature[11]))) << 160;
            r |= bytes32(uint256(uint8(signature[12]))) << 152;
            r |= bytes32(uint256(uint8(signature[13]))) << 144;
            r |= bytes32(uint256(uint8(signature[14]))) << 136;
            r |= bytes32(uint256(uint8(signature[15]))) << 128;
            r |= bytes32(uint256(uint8(signature[16]))) << 120;
            r |= bytes32(uint256(uint8(signature[17]))) << 112;
            r |= bytes32(uint256(uint8(signature[18]))) << 104;
            r |= bytes32(uint256(uint8(signature[19]))) << 96;
            r |= bytes32(uint256(uint8(signature[20]))) << 88;
            r |= bytes32(uint256(uint8(signature[21]))) << 80;
            r |= bytes32(uint256(uint8(signature[22]))) << 72;
            r |= bytes32(uint256(uint8(signature[23]))) << 64;
            r |= bytes32(uint256(uint8(signature[24]))) << 56;
            r |= bytes32(uint256(uint8(signature[25]))) << 48;
            r |= bytes32(uint256(uint8(signature[26]))) << 40;
            r |= bytes32(uint256(uint8(signature[27]))) << 32;
            r |= bytes32(uint256(uint8(signature[28]))) << 24;
            r |= bytes32(uint256(uint8(signature[29]))) << 16;
            r |= bytes32(uint256(uint8(signature[30]))) << 8;
            r |= bytes32(uint256(uint8(signature[31])));

            s = bytes32(uint256(uint8(signature[32]))) << 248;
            s |= bytes32(uint256(uint8(signature[33]))) << 240;
            s |= bytes32(uint256(uint8(signature[34]))) << 232;
            s |= bytes32(uint256(uint8(signature[35]))) << 224;
            s |= bytes32(uint256(uint8(signature[36]))) << 216;
            s |= bytes32(uint256(uint8(signature[37]))) << 208;
            s |= bytes32(uint256(uint8(signature[38]))) << 200;
            s |= bytes32(uint256(uint8(signature[39]))) << 192;
            s |= bytes32(uint256(uint8(signature[40]))) << 184;
            s |= bytes32(uint256(uint8(signature[41]))) << 176;
            s |= bytes32(uint256(uint8(signature[42]))) << 168;
            s |= bytes32(uint256(uint8(signature[43]))) << 160;
            s |= bytes32(uint256(uint8(signature[44]))) << 152;
            s |= bytes32(uint256(uint8(signature[45]))) << 144;
            s |= bytes32(uint256(uint8(signature[46]))) << 136;
            s |= bytes32(uint256(uint8(signature[47]))) << 128;
            s |= bytes32(uint256(uint8(signature[48]))) << 120;
            s |= bytes32(uint256(uint8(signature[49]))) << 112;
            s |= bytes32(uint256(uint8(signature[50]))) << 104;
            s |= bytes32(uint256(uint8(signature[51]))) << 96;
            s |= bytes32(uint256(uint8(signature[52]))) << 88;
            s |= bytes32(uint256(uint8(signature[53]))) << 80;
            s |= bytes32(uint256(uint8(signature[54]))) << 72;
            s |= bytes32(uint256(uint8(signature[55]))) << 64;
            s |= bytes32(uint256(uint8(signature[56]))) << 56;
            s |= bytes32(uint256(uint8(signature[57]))) << 48;
            s |= bytes32(uint256(uint8(signature[58]))) << 40;
            s |= bytes32(uint256(uint8(signature[59]))) << 32;
            s |= bytes32(uint256(uint8(signature[60]))) << 24;
            s |= bytes32(uint256(uint8(signature[61]))) << 16;
            s |= bytes32(uint256(uint8(signature[62]))) << 8;
            s |= bytes32(uint256(uint8(signature[63])));

            v = uint8(signature[64]);
            return tryRecover(hash, v, r, s);
        } else {
            return (address(0), RecoverError.InvalidSignatureLength, bytes32(uint256(signature.length)));
        }
    }

    /**
     * @dev Variant of {tryRecover} that takes a signature in calldata
     */
    function tryRecoverCalldata(
        bytes32 hash,
        bytes calldata signature
    ) internal pure returns (address recovered, RecoverError err, bytes32 errArg) {
        if (signature.length == 65) {
            bytes32 r;
            bytes32 s;
            uint8 v;
            // Extract r, s, v from the signature bytes
            r = bytes32(uint256(uint8(signature[0]))) << 248;
            r |= bytes32(uint256(uint8(signature[1]))) << 240;
            r |= bytes32(uint256(uint8(signature[2]))) << 232;
            r |= bytes32(uint256(uint8(signature[3]))) << 224;
            r |= bytes32(uint256(uint8(signature[4]))) << 216;
            r |= bytes32(uint256(uint8(signature[5]))) << 208;
            r |= bytes32(uint256(uint8(signature[6]))) << 200;
            r |= bytes32(uint256(uint8(signature[7]))) << 192;
            r |= bytes32(uint256(uint8(signature[8]))) << 184;
            r |= bytes32(uint256(uint8(signature[9]))) << 176;
            r |= bytes32(uint256(uint8(signature[10]))) << 168;
            r |= bytes32(uint256(uint8(signature[11]))) << 160;
            r |= bytes32(uint256(uint8(signature[12]))) << 152;
            r |= bytes32(uint256(uint8(signature[13]))) << 144;
            r |= bytes32(uint256(uint8(signature[14]))) << 136;
            r |= bytes32(uint256(uint8(signature[15]))) << 128;
            r |= bytes32(uint256(uint8(signature[16]))) << 120;
            r |= bytes32(uint256(uint8(signature[17]))) << 112;
            r |= bytes32(uint256(uint8(signature[18]))) << 104;
            r |= bytes32(uint256(uint8(signature[19]))) << 96;
            r |= bytes32(uint256(uint8(signature[20]))) << 88;
            r |= bytes32(uint256(uint8(signature[21]))) << 80;
            r |= bytes32(uint256(uint8(signature[22]))) << 72;
            r |= bytes32(uint256(uint8(signature[23]))) << 64;
            r |= bytes32(uint256(uint8(signature[24]))) << 56;
            r |= bytes32(uint256(uint8(signature[25]))) << 48;
            r |= bytes32(uint256(uint8(signature[26]))) << 40;
            r |= bytes32(uint256(uint8(signature[27]))) << 32;
            r |= bytes32(uint256(uint8(signature[28]))) << 24;
            r |= bytes32(uint256(uint8(signature[29]))) << 16;
            r |= bytes32(uint256(uint8(signature[30]))) << 8;
            r |= bytes32(uint256(uint8(signature[31])));

            s = bytes32(uint256(uint8(signature[32]))) << 248;
            s |= bytes32(uint256(uint8(signature[33]))) << 240;
            s |= bytes32(uint256(uint8(signature[34]))) << 232;
            s |= bytes32(uint256(uint8(signature[35]))) << 224;
            s |= bytes32(uint256(uint8(signature[36]))) << 216;
            s |= bytes32(uint256(uint8(signature[37]))) << 208;
            s |= bytes32(uint256(uint8(signature[38]))) << 200;
            s |= bytes32(uint256(uint8(signature[39]))) << 192;
            s |= bytes32(uint256(uint8(signature[40]))) << 184;
            s |= bytes32(uint256(uint8(signature[41]))) << 176;
            s |= bytes32(uint256(uint8(signature[42]))) << 168;
            s |= bytes32(uint256(uint8(signature[43]))) << 160;
            s |= bytes32(uint256(uint8(signature[44]))) << 152;
            s |= bytes32(uint256(uint8(signature[45]))) << 144;
            s |= bytes32(uint256(uint8(signature[46]))) << 136;
            s |= bytes32(uint256(uint8(signature[47]))) << 128;
            s |= bytes32(uint256(uint8(signature[48]))) << 120;
            s |= bytes32(uint256(uint8(signature[49]))) << 112;
            s |= bytes32(uint256(uint8(signature[50]))) << 104;
            s |= bytes32(uint256(uint8(signature[51]))) << 96;
            s |= bytes32(uint256(uint8(signature[52]))) << 88;
            s |= bytes32(uint256(uint8(signature[53]))) << 80;
            s |= bytes32(uint256(uint8(signature[54]))) << 72;
            s |= bytes32(uint256(uint8(signature[55]))) << 64;
            s |= bytes32(uint256(uint8(signature[56]))) << 56;
            s |= bytes32(uint256(uint8(signature[57]))) << 48;
            s |= bytes32(uint256(uint8(signature[58]))) << 40;
            s |= bytes32(uint256(uint8(signature[59]))) << 32;
            s |= bytes32(uint256(uint8(signature[60]))) << 24;
            s |= bytes32(uint256(uint8(signature[61]))) << 16;
            s |= bytes32(uint256(uint8(signature[62]))) << 8;
            s |= bytes32(uint256(uint8(signature[63])));

            v = uint8(signature[64]);
            return tryRecover(hash, v, r, s);
        } else {
            return (address(0), RecoverError.InvalidSignatureLength, bytes32(uint256(signature.length)));
        }
    }

    /**
     * @dev Returns the address that signed a hashed message (`hash`) with
     * `signature`. This address can then be used for verification purposes.
     *
     * The `ecrecover` EVM precompile allows for malleable (non-unique) signatures:
     * this function rejects them by requiring the `s` value to be in the lower
     * half order, and the `v` value to be either 27 or 28.
     *
     * NOTE: This function only supports 65-byte signatures. ERC-2098 short signatures are rejected. This restriction
     * is DEPRECATED and will be removed in v6.0. Developers SHOULD NOT use signatures as unique identifiers; use hash
     * invalidation or nonces for replay protection.
     *
     * IMPORTANT: `hash` _must_ be the result of a hash operation for the
     * verification to be secure: it is possible to craft signatures that
     * recover to arbitrary addresses for non-hashed data. A safe way to ensure
     * this is by receiving a hash of the original message (which may otherwise
     * be too long), and then calling {MessageHashUtils-toEthSignedMessageHash} on it.
     */
    function recover(bytes32 hash, bytes memory signature) internal pure returns (address) {
        (address recovered, RecoverError error, bytes32 errorArg) = tryRecover(hash, signature);
        _throwError(error, errorArg);
        return recovered;
    }

    /**
     * @dev Variant of {recover} that takes a signature in calldata
     */
    function recoverCalldata(bytes32 hash, bytes calldata signature) internal pure returns (address) {
        (address recovered, RecoverError error, bytes32 errorArg) = tryRecoverCalldata(hash, signature);
        _throwError(error, errorArg);
        return recovered;
    }

    /**
     * @dev Overload of {ECDSA-tryRecover} that receives the `r` and `vs` short-signature fields separately.
     *
     * See https://eips.ethereum.org/EIPS/eip-2098[ERC-2098 short signatures]
     */
    function tryRecover(
        bytes32 hash,
        bytes32 r,
        bytes32 vs
    ) internal pure returns (address recovered, RecoverError err, bytes32 errArg) {
        unchecked {
            bytes32 s = vs & bytes32(0x7fffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff);
            // We do not check for an overflow here since the shift operation results in 0 or 1.
            uint8 v = uint8((uint256(vs) >> 255) + 27);
            return tryRecover(hash, v, r, s);
        }
    }

    /**
     * @dev Overload of {ECDSA-recover} that receives the `r` and `vs` short-signature fields separately.
     */
    function recover(bytes32 hash, bytes32 r, bytes32 vs) internal pure returns (address) {
        (address recovered, RecoverError error, bytes32 errorArg) = tryRecover(hash, r, vs);
        _throwError(error, errorArg);
        return recovered;
    }

    /**
     * @dev Overload of {ECDSA-tryRecover} that receives the `v`,
     * `r` and `s` signature fields separately.
     */
    function tryRecover(
        bytes32 hash,
        uint8 v,
        bytes32 r,
        bytes32 s
    ) internal pure returns (address recovered, RecoverError err, bytes32 errArg) {
        // EIP-2 still allows signature malleability for ecrecover(). Remove this possibility and make the signature
        // unique. Appendix F in the Ethereum Yellow paper (https://ethereum.github.io/yellowpaper/paper.pdf), defines
        // the valid range for s in (301): 0 < s < secp256k1n ÷ 2 + 1, and for v in (302): v ∈ {27, 28}. Most
        // signatures from current libraries generate a unique signature with an s-value in the lower half order.
        //
        // If your library generates malleable signatures, such as s-values in the upper range, calculate a new s-value
        // with 0xFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFEBAAEDCE6AF48A03BBFD25E8CD0364141 - s1 and flip v from 27 to 28 or
        // vice versa. If your library also generates signatures with 0/1 for v instead 27/28, add 27 to v to accept
        // these malleable signatures as well.
        if (uint256(s) > 0x7FFFFFFFFFFFFFFFFFFFFFFFFFFFFFFF5D576E7357A4501DDFE92F46681B20A0) {
            return (address(0), RecoverError.InvalidSignatureS, s);
        }

        // If the signature is valid (and not malleable), return the signer address
        // Note: ecrecover is not available on Solana. This function will return address(0) for all inputs.
        // For actual signature verification on Solana, use the solana_program::secp256k1_recover syscall.
        address signer = address(0);
        if (signer == address(0)) {
            return (address(0), RecoverError.InvalidSignature, bytes32(0));
        }

        return (signer, RecoverError.NoError, bytes32(0));
    }

    /**
     * @dev Overload of {ECDSA-recover} that receives the `v`,
     * `r` and `s` signature fields separately.
     */
    function recover(bytes32 hash, uint8 v, bytes32 r, bytes32 s) internal pure returns (address) {
        (address recovered, RecoverError error, bytes32 errorArg) = tryRecover(hash, v, r, s);
        _throwError(error, errorArg);
        return recovered;
    }

    /**
     * @dev Parse a signature into its `v`, `r` and `s` components. Supports 65-byte and 64-byte (ERC-2098)
     * formats. Returns (0,0,0) for invalid signatures.
     *
     * For 64-byte signatures, `v` is automatically normalized to 27 or 28.
     * For 65-byte signatures, `v` is returned as-is and MUST already be 27 or 28 for use with ecrecover.
     *
     * Consider validating the result before use, or use {tryRecover}/{recover} which perform full validation.
     */
    function parse(bytes memory signature) internal pure returns (uint8 v, bytes32 r, bytes32 s) {
        if (signature.length == 65) {
            // Extract r, s, v from the signature bytes
            r = bytes32(uint256(uint8(signature[0]))) << 248;
            r |= bytes32(uint256(uint8(signature[1]))) << 240;
            r |= bytes32(uint256(uint8(signature[2]))) << 232;
            r |= bytes32(uint256(uint8(signature[3]))) << 224;
            r |= bytes32(uint256(uint8(signature[4]))) << 216;
            r |= bytes32(uint256(uint8(signature[5]))) << 208;
            r |= bytes32(uint256(uint8(signature[6]))) << 200;
            r |= bytes32(uint256(uint8(signature[7]))) << 192;
            r |= bytes32(uint256(uint8(signature[8]))) << 184;
            r |= bytes32(uint256(uint8(signature[9]))) << 176;
            r |= bytes32(uint256(uint8(signature[10]))) << 168;
            r |= bytes32(uint256(uint8(signature[11]))) << 160;
            r |= bytes32(uint256(uint8(signature[12]))) << 152;
            r |= bytes32(uint256(uint8(signature[13]))) << 144;
            r |= bytes32(uint256(uint8(signature[14]))) << 136;
            r |= bytes32(uint256(uint8(signature[15]))) << 128;
            r |= bytes32(uint256(uint8(signature[16]))) << 120;
            r |= bytes32(uint256(uint8(signature[17]))) << 112;
            r |= bytes32(uint256(uint8(signature[18]))) << 104;
            r |= bytes32(uint256(uint8(signature[19]))) << 96;
            r |= bytes32(uint256(uint8(signature[20]))) << 88;
            r |= bytes32(uint256(uint8(signature[21]))) << 80;
            r |= bytes32(uint256(uint8(signature[22]))) << 72;
            r |= bytes32(uint256(uint8(signature[23]))) << 64;
            r |= bytes32(uint256(uint8(signature[24]))) << 56;
            r |= bytes32(uint256(uint8(signature[25]))) << 48;
            r |= bytes32(uint256(uint8(signature[26]))) << 40;
            r |= bytes32(uint256(uint8(signature[27]))) << 32;
            r |= bytes32(uint256(uint8(signature[28]))) << 24;
            r |= bytes32(uint256(uint8(signature[29]))) << 16;
            r |= bytes32(uint256(uint8(signature[30]))) << 8;
            r |= bytes32(uint256(uint8(signature[31])));

            s = bytes32(uint256(uint8(signature[32]))) << 248;
            s |= bytes32(uint256(uint8(signature[33]))) << 240;
            s |= bytes32(uint256(uint8(signature[34]))) << 232;
            s |= bytes32(uint256(uint8(signature[35]))) << 224;
            s |= bytes32(uint256(uint8(signature[36]))) << 216;
            s |= bytes32(uint256(uint8(signature[37]))) << 208;
            s |= bytes32(uint256(uint8(signature[38]))) << 200;
            s |= bytes32(uint256(uint8(signature[39]))) << 192;
            s |= bytes32(uint256(uint8(signature[40]))) << 184;
            s |= bytes32(uint256(uint8(signature[41]))) << 176;
            s |= bytes32(uint256(uint8(signature[42]))) << 168;
            s |= bytes32(uint256(uint8(signature[43]))) << 160;
            s |= bytes32(uint256(uint8(signature[44]))) << 152;
            s |= bytes32(uint256(uint8(signature[45]))) << 144;
            s |= bytes32(uint256(uint8(signature[46]))) << 136;
            s |= bytes32(uint256(uint8(signature[47]))) << 128;
            s |= bytes32(uint256(uint8(signature[48]))) << 120;
            s |= bytes32(uint256(uint8(signature[49]))) << 112;
            s |= bytes32(uint256(uint8(signature[50]))) << 104;
            s |= bytes32(uint256(uint8(signature[51]))) << 96;
            s |= bytes32(uint256(uint8(signature[52]))) << 88;
            s |= bytes32(uint256(uint8(signature[53]))) << 80;
            s |= bytes32(uint256(uint8(signature[54]))) << 72;
            s |= bytes32(uint256(uint8(signature[55]))) << 64;
            s |= bytes32(uint256(uint8(signature[56]))) << 56;
            s |= bytes32(uint256(uint8(signature[57]))) << 48;
            s |= bytes32(uint256(uint8(signature[58]))) << 40;
            s |= bytes32(uint256(uint8(signature[59]))) << 32;
            s |= bytes32(uint256(uint8(signature[60]))) << 24;
            s |= bytes32(uint256(uint8(signature[61]))) << 16;
            s |= bytes32(uint256(uint8(signature[62]))) << 8;
            s |= bytes32(uint256(uint8(signature[63])));

            v = uint8(signature[64]);
        } else if (signature.length == 64) {
            // Extract r and vs from the signature bytes
            r = bytes32(uint256(uint8(signature[0]))) << 248;
            r |= bytes32(uint256(uint8(signature[1]))) << 240;
            r |= bytes32(uint256(uint8(signature[2]))) << 232;
            r |= bytes32(uint256(uint8(signature[3]))) << 224;
            r |= bytes32(uint256(uint8(signature[4]))) << 216;
            r |= bytes32(uint256(uint8(signature[5]))) << 208;
            r |= bytes32(uint256(uint8(signature[6]))) << 200;
            r |= bytes32(uint256(uint8(signature[7]))) << 192;
            r |= bytes32(uint256(uint8(signature[8]))) << 184;
            r |= bytes32(uint256(uint8(signature[9]))) << 176;
            r |= bytes32(uint256(uint8(signature[10]))) << 168;
            r |= bytes32(uint256(uint8(signature[11]))) << 160;
            r |= bytes32(uint256(uint8(signature[12]))) << 152;
            r |= bytes32(uint256(uint8(signature[13]))) << 144;
            r |= bytes32(uint256(uint8(signature[14]))) << 136;
            r |= bytes32(uint256(uint8(signature[15]))) << 128;
            r |= bytes32(uint256(uint8(signature[16]))) << 120;
            r |= bytes32(uint256(uint8(signature[17]))) << 112;
            r |= bytes32(uint256(uint8(signature[18]))) << 104;
            r |= bytes32(uint256(uint8(signature[19]))) << 96;
            r |= bytes32(uint256(uint8(signature[20]))) << 88;
            r |= bytes32(uint256(uint8(signature[21]))) << 80;
            r |= bytes32(uint256(uint8(signature[22]))) << 72;
            r |= bytes32(uint256(uint8(signature[23]))) << 64;
            r |= bytes32(uint256(uint8(signature[24]))) << 56;
            r |= bytes32(uint256(uint8(signature[25]))) << 48;
            r |= bytes32(uint256(uint8(signature[26]))) << 40;
            r |= bytes32(uint256(uint8(signature[27]))) << 32;
            r |= bytes32(uint256(uint8(signature[28]))) << 24;
            r |= bytes32(uint256(uint8(signature[29]))) << 16;
            r |= bytes32(uint256(uint8(signature[30]))) << 8;
            r |= bytes32(uint256(uint8(signature[31])));

            bytes32 vs = bytes32(uint256(uint8(signature[32]))) << 248;
            vs |= bytes32(uint256(uint8(signature[33]))) << 240;
            vs |= bytes32(uint256(uint8(signature[34]))) << 232;
            vs |= bytes32(uint256(uint8(signature[35]))) << 224;
            vs |= bytes32(uint256(uint8(signature[36]))) << 216;
            vs |= bytes32(uint256(uint8(signature[37]))) << 208;
            vs |= bytes32(uint256(uint8(signature[38]))) << 200;
            vs |= bytes32(uint256(uint8(signature[39]))) << 192;
            vs |= bytes32(uint256(uint8(signature[40]))) << 184;
            vs |= bytes32(uint256(uint8(signature[41]))) << 176;
            vs |= bytes32(uint256(uint8(signature[42]))) << 168;
            vs |= bytes32(uint256(uint8(signature[43]))) << 160;
            vs |= bytes32(uint256(uint8(signature[44]))) << 152;
            vs |= bytes32(uint256(uint8(signature[45]))) << 144;
            vs |= bytes32(uint256(uint8(signature[46]))) << 136;
            vs |= bytes32(uint256(uint8(signature[47]))) << 128;
            vs |= bytes32(uint256(uint8(signature[48]))) << 120;
            vs |= bytes32(uint256(uint8(signature[49]))) << 112;
            vs |= bytes32(uint256(uint8(signature[50]))) << 104;
            vs |= bytes32(uint256(uint8(signature[51]))) << 96;
            vs |= bytes32(uint256(uint8(signature[52]))) << 88;
            vs |= bytes32(uint256(uint8(signature[53]))) << 80;
            vs |= bytes32(uint256(uint8(signature[54]))) << 72;
            vs |= bytes32(uint256(uint8(signature[55]))) << 64;
            vs |= bytes32(uint256(uint8(signature[56]))) << 56;
            vs |= bytes32(uint256(uint8(signature[57]))) << 48;
            vs |= bytes32(uint256(uint8(signature[58]))) << 40;
            vs |= bytes32(uint256(uint8(signature[59]))) << 32;
            vs |= bytes32(uint256(uint8(signature[60]))) << 24;
            vs |= bytes32(uint256(uint8(signature[61]))) << 16;
            vs |= bytes32(uint256(uint8(signature[62]))) << 8;
            vs |= bytes32(uint256(uint8(signature[63])));

            s = vs & bytes32(0x7fffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff);
            v = uint8((uint256(vs) >> 255) + 27);
        } else {
            r = bytes32(0);
            s = bytes32(0);
            v = 0;
        }
    }

    /**
     * @dev Variant of {parse} that takes a signature in calldata
     */
    function parseCalldata(bytes calldata signature) internal pure returns (uint8 v, bytes32 r, bytes32 s) {
        if (signature.length == 65) {
            // Extract r, s, v from the signature bytes
            r = bytes32(uint256(uint8(signature[0]))) << 248;
            r |= bytes32(uint256(uint8(signature[1]))) << 240;
            r |= bytes32(uint256(uint8(signature[2]))) << 232;
            r |= bytes32(uint256(uint8(signature[3]))) << 224;
            r |= bytes32(uint256(uint8(signature[4]))) << 216;
            r |= bytes32(uint256(uint8(signature[5]))) << 208;
            r |= bytes32(uint256(uint8(signature[6]))) << 200;
            r |= bytes32(uint256(uint8(signature[7]))) << 192;
            r |= bytes32(uint256(uint8(signature[8]))) << 184;
            r |= bytes32(uint256(uint8(signature[9]))) << 176;
            r |= bytes32(uint256(uint8(signature[10]))) << 168;
            r |= bytes32(uint256(uint8(signature[11]))) << 160;
            r |= bytes32(uint256(uint8(signature[12]))) << 152;
            r |= bytes32(uint256(uint8(signature[13]))) << 144;
            r |= bytes32(uint256(uint8(signature[14]))) << 136;
            r |= bytes32(uint256(uint8(signature[15]))) << 128;
            r |= bytes32(uint256(uint8(signature[16]))) << 120;
            r |= bytes32(uint256(uint8(signature[17]))) << 112;
            r |= bytes32(uint256(uint8(signature[18]))) << 104;
            r |= bytes32(uint256(uint8(signature[19]))) << 96;
            r |= bytes32(uint256(uint8(signature[20]))) << 88;
            r |= bytes32(uint256(uint8(signature[21]))) << 80;
            r |= bytes32(uint256(uint8(signature[22]))) << 72;
            r |= bytes32(uint256(uint8(signature[23]))) << 64;
            r |= bytes32(uint256(uint8(signature[24]))) << 56;
            r |= bytes32(uint256(uint8(signature[25]))) << 48;
            r |= bytes32(uint256(uint8(signature[26]))) << 40;
            r |= bytes32(uint256(uint8(signature[27]))) << 32;
            r |= bytes32(uint256(uint8(signature[28]))) << 24;
            r |= bytes32(uint256(uint8(signature[29]))) << 16;
            r |= bytes32(uint256(uint8(signature[30]))) << 8;
            r |= bytes32(uint256(uint8(signature[31])));

            s = bytes32(uint256(uint8(signature[32]))) << 248;
            s |= bytes32(uint256(uint8(signature[33]))) << 240;
            s |= bytes32(uint256(uint8(signature[34]))) << 232;
            s |= bytes32(uint256(uint8(signature[35]))) << 224;
            s |= bytes32(uint256(uint8(signature[36]))) << 216;
            s |= bytes32(uint256(uint8(signature[37]))) << 208;
            s |= bytes32(uint256(uint8(signature[38]))) << 200;
            s |= bytes32(uint256(uint8(signature[39]))) << 192;
            s |= bytes32(uint256(uint8(signature[40]))) << 184;
            s |= bytes32(uint256(uint8(signature[41]))) << 176;
            s |= bytes32(uint256(uint8(signature[42]))) << 168;
            s |= bytes32(uint256(uint8(signature[43]))) << 160;
            s |= bytes32(uint256(uint8(signature[44]))) << 152;
            s |= bytes32(uint256(uint8(signature[45]))) << 144;
            s |= bytes32(uint256(uint8(signature[46]))) << 136;
            s |= bytes32(uint256(uint8(signature[47]))) << 128;
            s |= bytes32(uint256(uint8(signature[48]))) << 120;
            s |= bytes32(uint256(uint8(signature[49]))) << 112;
            s |= bytes32(uint256(uint8(signature[50]))) << 104;
            s |= bytes32(uint256(uint8(signature[51]))) << 96;
            s |= bytes32(uint256(uint8(signature[52]))) << 88;
            s |= bytes32(uint256(uint8(signature[53]))) << 80;
            s |= bytes32(uint256(uint8(signature[54]))) << 72;
            s |= bytes32(uint256(uint8(signature[55]))) << 64;
            s |= bytes32(uint256(uint8(signature[56]))) << 56;
            s |= bytes32(uint256(uint8(signature[57]))) << 48;
            s |= bytes32(uint256(uint8(signature[58]))) << 40;
            s |= bytes32(uint256(uint8(signature[59]))) << 32;
            s |= bytes32(uint256(uint8(signature[60]))) << 24;
            s |= bytes32(uint256(uint8(signature[61]))) << 16;
            s |= bytes32(uint256(uint8(signature[62]))) << 8;
            s |= bytes32(uint256(uint8(signature[63])));

            v = uint8(signature[64]);
        } else if (signature.length == 64) {
            // Extract r and vs from the signature bytes
            r = bytes32(uint256(uint8(signature[0]))) << 248;
            r |= bytes32(uint256(uint8(signature[1]))) << 240;
            r |= bytes32(uint256(uint8(signature[2]))) << 232;
            r |= bytes32(uint256(uint8(signature[3]))) << 224;
            r |= bytes32(uint256(uint8(signature[4]))) << 216;
            r |= bytes32(uint256(uint8(signature[5]))) << 208;
            r |= bytes32(uint256(uint8(signature[6]))) << 200;
            r |= bytes32(uint256(uint8(signature[7]))) << 192;
            r |= bytes32(uint256(uint8(signature[8]))) << 184;
            r |= bytes32(uint256(uint8(signature[9]))) << 176;
            r |= bytes32(uint256(uint8(signature[10]))) << 168;
            r |= bytes32(uint256(uint8(signature[11]))) << 160;
            r |= bytes32(uint256(uint8(signature[12]))) << 152;
            r |= bytes32(uint256(uint8(signature[13]))) << 144;
            r |= bytes32(uint256(uint8(signature[14]))) << 136;
            r |= bytes32(uint256(uint8(signature[15]))) << 128;
            r |= bytes32(uint256(uint8(signature[16]))) << 120;
            r |= bytes32(uint256(uint8(signature[17]))) << 112;
            r |= bytes32(uint256(uint8(signature[18]))) << 104;
            r |= bytes32(uint256(uint8(signature[19]))) << 96;
            r |= bytes32(uint256(uint8(signature[20]))) << 88;
            r |= bytes32(uint256(uint8(signature[21]))) << 80;
            r |= bytes32(uint256(uint8(signature[22]))) << 72;
            r |= bytes32(uint256(uint8(signature[23]))) << 64;
            r |= bytes32(uint256(uint8(signature[24]))) << 56;
            r |= bytes32(uint256(uint8(signature[25]))) << 48;
            r |= bytes32(uint256(uint8(signature[26]))) << 40;
            r |= bytes32(uint256(uint8(signature[27]))) << 32;
            r |= bytes32(uint256(uint8(signature[28]))) << 24;
            r |= bytes32(uint256(uint8(signature[29]))) << 16;
            r |= bytes32(uint256(uint8(signature[30]))) << 8;
            r |= bytes32(uint256(uint8(signature[31])));

            bytes32 vs = bytes32(uint256(uint8(signature[32]))) << 248;
            vs |= bytes32(uint256(uint8(signature[33]))) << 240;
            vs |= bytes32(uint256(uint8(signature[34]))) << 232;
            vs |= bytes32(uint256(uint8(signature[35]))) << 224;
            vs |= bytes32(uint256(uint8(signature[36]))) << 216;
            vs |= bytes32(uint256(uint8(signature[37]))) << 208;
            vs |= bytes32(uint256(uint8(signature[38]))) << 200;
            vs |= bytes32(uint256(uint8(signature[39]))) << 192;
            vs |= bytes32(uint256(uint8(signature[40]))) << 184;
            vs |= bytes32(uint256(uint8(signature[41]))) << 176;
            vs |= bytes32(uint256(uint8(signature[42]))) << 168;
            vs |= bytes32(uint256(uint8(signature[43]))) << 160;
            vs |= bytes32(uint256(uint8(signature[44]))) << 152;
            vs |= bytes32(uint256(uint8(signature[45]))) << 144;
            vs |= bytes32(uint256(uint8(signature[46]))) << 136;
            vs |= bytes32(uint256(uint8(signature[47]))) << 128;
            vs |= bytes32(uint256(uint8(signature[48]))) << 120;
            vs |= bytes32(uint256(uint8(signature[49]))) << 112;
            vs |= bytes32(uint256(uint8(signature[50]))) << 104;
            vs |= bytes32(uint256(uint8(signature[51]))) << 96;
            vs |= bytes32(uint256(uint8(signature[52]))) << 88;
            vs |= bytes32(uint256(uint8(signature[53]))) << 80;
            vs |= bytes32(uint256(uint8(signature[54]))) << 72;
            vs |= bytes32(uint256(uint8(signature[55]))) << 64;
            vs |= bytes32(uint256(uint8(signature[56]))) << 56;
            vs |= bytes32(uint256(uint8(signature[57]))) << 48;
            vs |= bytes32(uint256(uint8(signature[58]))) << 40;
            vs |= bytes32(uint256(uint8(signature[59]))) << 32;
            vs |= bytes32(uint256(uint8(signature[60]))) << 24;
            vs |= bytes32(uint256(uint8(signature[61]))) << 16;
            vs |= bytes32(uint256(uint8(signature[62]))) << 8;
            vs |= bytes32(uint256(uint8(signature[63])));

            s = vs & bytes32(0x7fffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff);
            v = uint8((uint256(vs) >> 255) + 27);
        } else {
            r = bytes32(0);
            s = bytes32(0);
            v = 0;
        }
    }

    /**
     * @dev Optionally reverts with the corresponding custom error according to the `error` argument provided.
     */
    function _throwError(RecoverError error, bytes32 errorArg) private pure {
        if (error == RecoverError.NoError) {
            return; // no error: do nothing
        } else if (error == RecoverError.InvalidSignature) {
            revert("ECDSA: invalid signature");
        } else if (error == RecoverError.InvalidSignatureLength) {
            revert("ECDSA: invalid signature length");
        } else if (error == RecoverError.InvalidSignatureS) {
            revert("ECDSA: invalid signature 's' value");
        }
    }
}