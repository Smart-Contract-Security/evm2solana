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
     * @dev The signature is invalid.
     */
    error ECDSAInvalidSignature();

    /**
     * @dev The signature has an invalid length.
     */
    error ECDSAInvalidSignatureLength(uint256 length);

    /**
     * @dev The signature has an S value that is in the upper half order.
     */
    error ECDSAInvalidSignatureS(bytes32 s);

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
            r = bytes32(uint256(uint8(signature[0])));
            r = (r << 8) | bytes32(uint256(uint8(signature[1])));
            r = (r << 8) | bytes32(uint256(uint8(signature[2])));
            r = (r << 8) | bytes32(uint256(uint8(signature[3])));
            r = (r << 8) | bytes32(uint256(uint8(signature[4])));
            r = (r << 8) | bytes32(uint256(uint8(signature[5])));
            r = (r << 8) | bytes32(uint256(uint8(signature[6])));
            r = (r << 8) | bytes32(uint256(uint8(signature[7])));
            r = (r << 8) | bytes32(uint256(uint8(signature[8])));
            r = (r << 8) | bytes32(uint256(uint8(signature[9])));
            r = (r << 8) | bytes32(uint256(uint8(signature[10])));
            r = (r << 8) | bytes32(uint256(uint8(signature[11])));
            r = (r << 8) | bytes32(uint256(uint8(signature[12])));
            r = (r << 8) | bytes32(uint256(uint8(signature[13])));
            r = (r << 8) | bytes32(uint256(uint8(signature[14])));
            r = (r << 8) | bytes32(uint256(uint8(signature[15])));
            r = (r << 8) | bytes32(uint256(uint8(signature[16])));
            r = (r << 8) | bytes32(uint256(uint8(signature[17])));
            r = (r << 8) | bytes32(uint256(uint8(signature[18])));
            r = (r << 8) | bytes32(uint256(uint8(signature[19])));
            r = (r << 8) | bytes32(uint256(uint8(signature[20])));
            r = (r << 8) | bytes32(uint256(uint8(signature[21])));
            r = (r << 8) | bytes32(uint256(uint8(signature[22])));
            r = (r << 8) | bytes32(uint256(uint8(signature[23])));
            r = (r << 8) | bytes32(uint256(uint8(signature[24])));
            r = (r << 8) | bytes32(uint256(uint8(signature[25])));
            r = (r << 8) | bytes32(uint256(uint8(signature[26])));
            r = (r << 8) | bytes32(uint256(uint8(signature[27])));
            r = (r << 8) | bytes32(uint256(uint8(signature[28])));
            r = (r << 8) | bytes32(uint256(uint8(signature[29])));
            r = (r << 8) | bytes32(uint256(uint8(signature[30])));
            r = (r << 8) | bytes32(uint256(uint8(signature[31])));

            s = bytes32(uint256(uint8(signature[32])));
            s = (s << 8) | bytes32(uint256(uint8(signature[33])));
            s = (s << 8) | bytes32(uint256(uint8(signature[34])));
            s = (s << 8) | bytes32(uint256(uint8(signature[35])));
            s = (s << 8) | bytes32(uint256(uint8(signature[36])));
            s = (s << 8) | bytes32(uint256(uint8(signature[37])));
            s = (s << 8) | bytes32(uint256(uint8(signature[38])));
            s = (s << 8) | bytes32(uint256(uint8(signature[39])));
            s = (s << 8) | bytes32(uint256(uint8(signature[40])));
            s = (s << 8) | bytes32(uint256(uint8(signature[41])));
            s = (s << 8) | bytes32(uint256(uint8(signature[42])));
            s = (s << 8) | bytes32(uint256(uint8(signature[43])));
            s = (s << 8) | bytes32(uint256(uint8(signature[44])));
            s = (s << 8) | bytes32(uint256(uint8(signature[45])));
            s = (s << 8) | bytes32(uint256(uint8(signature[46])));
            s = (s << 8) | bytes32(uint256(uint8(signature[47])));
            s = (s << 8) | bytes32(uint256(uint8(signature[48])));
            s = (s << 8) | bytes32(uint256(uint8(signature[49])));
            s = (s << 8) | bytes32(uint256(uint8(signature[50])));
            s = (s << 8) | bytes32(uint256(uint8(signature[51])));
            s = (s << 8) | bytes32(uint256(uint8(signature[52])));
            s = (s << 8) | bytes32(uint256(uint8(signature[53])));
            s = (s << 8) | bytes32(uint256(uint8(signature[54])));
            s = (s << 8) | bytes32(uint256(uint8(signature[55])));
            s = (s << 8) | bytes32(uint256(uint8(signature[56])));
            s = (s << 8) | bytes32(uint256(uint8(signature[57])));
            s = (s << 8) | bytes32(uint256(uint8(signature[58])));
            s = (s << 8) | bytes32(uint256(uint8(signature[59])));
            s = (s << 8) | bytes32(uint256(uint8(signature[60])));
            s = (s << 8) | bytes32(uint256(uint8(signature[61])));
            s = (s << 8) | bytes32(uint256(uint8(signature[62])));
            s = (s << 8) | bytes32(uint256(uint8(signature[63])));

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
            // Extract r, s, v from the calldata signature
            r = bytes32(uint256(uint8(signature[0])));
            r = (r << 8) | bytes32(uint256(uint8(signature[1])));
            r = (r << 8) | bytes32(uint256(uint8(signature[2])));
            r = (r << 8) | bytes32(uint256(uint8(signature[3])));
            r = (r << 8) | bytes32(uint256(uint8(signature[4])));
            r = (r << 8) | bytes32(uint256(uint8(signature[5])));
            r = (r << 8) | bytes32(uint256(uint8(signature[6])));
            r = (r << 8) | bytes32(uint256(uint8(signature[7])));
            r = (r << 8) | bytes32(uint256(uint8(signature[8])));
            r = (r << 8) | bytes32(uint256(uint8(signature[9])));
            r = (r << 8) | bytes32(uint256(uint8(signature[10])));
            r = (r << 8) | bytes32(uint256(uint8(signature[11])));
            r = (r << 8) | bytes32(uint256(uint8(signature[12])));
            r = (r << 8) | bytes32(uint256(uint8(signature[13])));
            r = (r << 8) | bytes32(uint256(uint8(signature[14])));
            r = (r << 8) | bytes32(uint256(uint8(signature[15])));
            r = (r << 8) | bytes32(uint256(uint8(signature[16])));
            r = (r << 8) | bytes32(uint256(uint8(signature[17])));
            r = (r << 8) | bytes32(uint256(uint8(signature[18])));
            r = (r << 8) | bytes32(uint256(uint8(signature[19])));
            r = (r << 8) | bytes32(uint256(uint8(signature[20])));
            r = (r << 8) | bytes32(uint256(uint8(signature[21])));
            r = (r << 8) | bytes32(uint256(uint8(signature[22])));
            r = (r << 8) | bytes32(uint256(uint8(signature[23])));
            r = (r << 8) | bytes32(uint256(uint8(signature[24])));
            r = (r << 8) | bytes32(uint256(uint8(signature[25])));
            r = (r << 8) | bytes32(uint256(uint8(signature[26])));
            r = (r << 8) | bytes32(uint256(uint8(signature[27])));
            r = (r << 8) | bytes32(uint256(uint8(signature[28])));
            r = (r << 8) | bytes32(uint256(uint8(signature[29])));
            r = (r << 8) | bytes32(uint256(uint8(signature[30])));
            r = (r << 8) | bytes32(uint256(uint8(signature[31])));

            s = bytes32(uint256(uint8(signature[32])));
            s = (s << 8) | bytes32(uint256(uint8(signature[33])));
            s = (s << 8) | bytes32(uint256(uint8(signature[34])));
            s = (s << 8) | bytes32(uint256(uint8(signature[35])));
            s = (s << 8) | bytes32(uint256(uint8(signature[36])));
            s = (s << 8) | bytes32(uint256(uint8(signature[37])));
            s = (s << 8) | bytes32(uint256(uint8(signature[38])));
            s = (s << 8) | bytes32(uint256(uint8(signature[39])));
            s = (s << 8) | bytes32(uint256(uint8(signature[40])));
            s = (s << 8) | bytes32(uint256(uint8(signature[41])));
            s = (s << 8) | bytes32(uint256(uint8(signature[42])));
            s = (s << 8) | bytes32(uint256(uint8(signature[43])));
            s = (s << 8) | bytes32(uint256(uint8(signature[44])));
            s = (s << 8) | bytes32(uint256(uint8(signature[45])));
            s = (s << 8) | bytes32(uint256(uint8(signature[46])));
            s = (s << 8) | bytes32(uint256(uint8(signature[47])));
            s = (s << 8) | bytes32(uint256(uint8(signature[48])));
            s = (s << 8) | bytes32(uint256(uint8(signature[49])));
            s = (s << 8) | bytes32(uint256(uint8(signature[50])));
            s = (s << 8) | bytes32(uint256(uint8(signature[51])));
            s = (s << 8) | bytes32(uint256(uint8(signature[52])));
            s = (s << 8) | bytes32(uint256(uint8(signature[53])));
            s = (s << 8) | bytes32(uint256(uint8(signature[54])));
            s = (s << 8) | bytes32(uint256(uint8(signature[55])));
            s = (s << 8) | bytes32(uint256(uint8(signature[56])));
            s = (s << 8) | bytes32(uint256(uint8(signature[57])));
            s = (s << 8) | bytes32(uint256(uint8(signature[58])));
            s = (s << 8) | bytes32(uint256(uint8(signature[59])));
            s = (s << 8) | bytes32(uint256(uint8(signature[60])));
            s = (s << 8) | bytes32(uint256(uint8(signature[61])));
            s = (s << 8) | bytes32(uint256(uint8(signature[62])));
            s = (s << 8) | bytes32(uint256(uint8(signature[63])));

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
        // Note: ecrecover is not available on Solana. This function will return address(0)
        // and an InvalidSignature error. For actual signature verification on Solana,
        // use the secp256k1 instruction directly.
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
            r = bytes32(uint256(uint8(signature[0])));
            r = (r << 8) | bytes32(uint256(uint8(signature[1])));
            r = (r << 8) | bytes32(uint256(uint8(signature[2])));
            r = (r << 8) | bytes32(uint256(uint8(signature[3])));
            r = (r << 8) | bytes32(uint256(uint8(signature[4])));
            r = (r << 8) | bytes32(uint256(uint8(signature[5])));
            r = (r << 8) | bytes32(uint256(uint8(signature[6])));
            r = (r << 8) | bytes32(uint256(uint8(signature[7])));
            r = (r << 8) | bytes32(uint256(uint8(signature[8])));
            r = (r << 8) | bytes32(uint256(uint8(signature[9])));
            r = (r << 8) | bytes32(uint256(uint8(signature[10])));
            r = (r << 8) | bytes32(uint256(uint8(signature[11])));
            r = (r << 8) | bytes32(uint256(uint8(signature[12])));
            r = (r << 8) | bytes32(uint256(uint8(signature[13])));
            r = (r << 8) | bytes32(uint256(uint8(signature[14])));
            r = (r << 8) | bytes32(uint256(uint8(signature[15])));
            r = (r << 8) | bytes32(uint256(uint8(signature[16])));
            r = (r << 8) | bytes32(uint256(uint8(signature[17])));
            r = (r << 8) | bytes32(uint256(uint8(signature[18])));
            r = (r << 8) | bytes32(uint256(uint8(signature[19])));
            r = (r << 8) | bytes32(uint256(uint8(signature[20])));
            r = (r << 8) | bytes32(uint256(uint8(signature[21])));
            r = (r << 8) | bytes32(uint256(uint8(signature[22])));
            r = (r << 8) | bytes32(uint256(uint8(signature[23])));
            r = (r << 8) | bytes32(uint256(uint8(signature[24])));
            r = (r << 8) | bytes32(uint256(uint8(signature[25])));
            r = (r << 8) | bytes32(uint256(uint8(signature[26])));
            r = (r << 8) | bytes32(uint256(uint8(signature[27])));
            r = (r << 8) | bytes32(uint256(uint8(signature[28])));
            r = (r << 8) | bytes32(uint256(uint8(signature[29])));
            r = (r << 8) | bytes32(uint256(uint8(signature[30])));
            r = (r << 8) | bytes32(uint256(uint8(signature[31])));

            s = bytes32(uint256(uint8(signature[32])));
            s = (s << 8) | bytes32(uint256(uint8(signature[33])));
            s = (s << 8) | bytes32(uint256(uint8(signature[34])));
            s = (s << 8) | bytes32(uint256(uint8(signature[35])));
            s = (s << 8) | bytes32(uint256(uint8(signature[36])));
            s = (s << 8) | bytes32(uint256(uint8(signature[37])));
            s = (s << 8) | bytes32(uint256(uint8(signature[38])));
            s = (s << 8) | bytes32(uint256(uint8(signature[39])));
            s = (s << 8) | bytes32(uint256(uint8(signature[40])));
            s = (s << 8) | bytes32(uint256(uint8(signature[41])));
            s = (s << 8) | bytes32(uint256(uint8(signature[42])));
            s = (s << 8) | bytes32(uint256(uint8(signature[43])));
            s = (s << 8) | bytes32(uint256(uint8(signature[44])));
            s = (s << 8) | bytes32(uint256(uint8(signature[45])));
            s = (s << 8) | bytes32(uint256(uint8(signature[46])));
            s = (s << 8) | bytes32(uint256(uint8(signature[47])));
            s = (s << 8) | bytes32(uint256(uint8(signature[48])));
            s = (s << 8) | bytes32(uint256(uint8(signature[49])));
            s = (s << 8) | bytes32(uint256(uint8(signature[50])));
            s = (s << 8) | bytes32(uint256(uint8(signature[51])));
            s = (s << 8) | bytes32(uint256(uint8(signature[52])));
            s = (s << 8) | bytes32(uint256(uint8(signature[53])));
            s = (s << 8) | bytes32(uint256(uint8(signature[54])));
            s = (s << 8) | bytes32(uint256(uint8(signature[55])));
            s = (s << 8) | bytes32(uint256(uint8(signature[56])));
            s = (s << 8) | bytes32(uint256(uint8(signature[57])));
            s = (s << 8) | bytes32(uint256(uint8(signature[58])));
            s = (s << 8) | bytes32(uint256(uint8(signature[59])));
            s = (s << 8) | bytes32(uint256(uint8(signature[60])));
            s = (s << 8) | bytes32(uint256(uint8(signature[61])));
            s = (s << 8) | bytes32(uint256(uint8(signature[62])));
            s = (s << 8) | bytes32(uint256(uint8(signature[63])));

            v = uint8(signature[64]);
        } else if (signature.length == 64) {
            bytes32 vs;
            vs = bytes32(uint256(uint8(signature[32])));
            vs = (vs << 8) | bytes32(uint256(uint8(signature[33])));
            vs = (vs << 8) | bytes32(uint256(uint8(signature[34])));
            vs = (vs << 8) | bytes32(uint256(uint8(signature[35])));
            vs = (vs << 8) | bytes32(uint256(uint8(signature[36])));
            vs = (vs << 8) | bytes32(uint256(uint8(signature[37])));
            vs = (vs << 8) | bytes32(uint256(uint8(signature[38])));
            vs = (vs << 8) | bytes32(uint256(uint8(signature[39])));
            vs = (vs << 8) | bytes32(uint256(uint8(signature[40])));
            vs = (vs << 8) | bytes32(uint256(uint8(signature[41])));
            vs = (vs << 8) | bytes32(uint256(uint8(signature[42])));
            vs = (vs << 8) | bytes32(uint256(uint8(signature[43])));
            vs = (vs << 8) | bytes32(uint256(uint8(signature[44])));
            vs = (vs << 8) | bytes32(uint256(uint8(signature[45])));
            vs = (vs << 8) | bytes32(uint256(uint8(signature[46])));
            vs = (vs << 8) | bytes32(uint256(uint8(signature[47])));
            vs = (vs << 8) | bytes32(uint256(uint8(signature[48])));
            vs = (vs << 8) | bytes32(uint256(uint8(signature[49])));
            vs = (vs << 8) | bytes32(uint256(uint8(signature[50])));
            vs = (vs << 8) | bytes32(uint256(uint8(signature[51])));
            vs = (vs << 8) | bytes32(uint256(uint8(signature[52])));
            vs = (vs << 8) | bytes32(uint256(uint8(signature[53])));
            vs = (vs << 8) | bytes32(uint256(uint8(signature[54])));
            vs = (vs << 8) | bytes32(uint256(uint8(signature[55])));
            vs = (vs << 8) | bytes32(uint256(uint8(signature[56])));
            vs = (vs << 8) | bytes32(uint256(uint8(signature[57])));
            vs = (vs << 8) | bytes32(uint256(uint8(signature[58])));
            vs = (vs << 8) | bytes32(uint256(uint8(signature[59])));
            vs = (vs << 8) | bytes32(uint256(uint8(signature[60])));
            vs = (vs << 8) | bytes32(uint256(uint8(signature[61])));
            vs = (vs << 8) | bytes32(uint256(uint8(signature[62])));
            vs = (vs << 8) | bytes32(uint256(uint8(signature[63])));

            r = bytes32(uint256(uint8(signature[0])));
            r = (r << 8) | bytes32(uint256(uint8(signature[1])));
            r = (r << 8) | bytes32(uint256(uint8(signature[2])));
            r = (r << 8) | bytes32(uint256(uint8(signature[3])));
            r = (r << 8) | bytes32(uint256(uint8(signature[4])));
            r = (r << 8) | bytes32(uint256(uint8(signature[5])));
            r = (r << 8) | bytes32(uint256(uint8(signature[6])));
            r = (r << 8) | bytes32(uint256(uint8(signature[7])));
            r = (r << 8) | bytes32(uint256(uint8(signature[8])));
            r = (r << 8) | bytes32(uint256(uint8(signature[9])));
            r = (r << 8) | bytes32(uint256(uint8(signature[10])));
            r = (r << 8) | bytes32(uint256(uint8(signature[11])));
            r = (r << 8) | bytes32(uint256(uint8(signature[12])));
            r = (r << 8) | bytes32(uint256(uint8(signature[13])));
            r = (r << 8) | bytes32(uint256(uint8(signature[14])));
            r = (r << 8) | bytes32(uint256(uint8(signature[15])));
            r = (r << 8) | bytes32(uint256(uint8(signature[16])));
            r = (r << 8) | bytes32(uint256(uint8(signature[17])));
            r = (r << 8) | bytes32(uint256(uint8(signature[18])));
            r = (r << 8) | bytes32(uint256(uint8(signature[19])));
            r = (r << 8) | bytes32(uint256(uint8(signature[20])));
            r = (r << 8) | bytes32(uint256(uint8(signature[21])));
            r = (r << 8) | bytes32(uint256(uint8(signature[22])));
            r = (r << 8) | bytes32(uint256(uint8(signature[23])));
            r = (r << 8) | bytes32(uint256(uint8(signature[24])));
            r = (r << 8) | bytes32(uint256(uint8(signature[25])));
            r = (r << 8) | bytes32(uint256(uint8(signature[26])));
            r = (r << 8) | bytes32(uint256(uint8(signature[27])));
            r = (r << 8) | bytes32(uint256(uint8(signature[28])));
            r = (r << 8) | bytes32(uint256(uint8(signature[29])));
            r = (r << 8) | bytes32(uint256(uint8(signature[30])));
            r = (r << 8) | bytes32(uint256(uint8(signature[31])));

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
            r = bytes32(uint256(uint8(signature[0])));
            r = (r << 8) | bytes32(uint256(uint8(signature[1])));
            r = (r << 8) | bytes32(uint256(uint8(signature[2])));
            r = (r << 8) | bytes32(uint256(uint8(signature[3])));
            r = (r << 8) | bytes32(uint256(uint8(signature[4])));
            r = (r << 8) | bytes32(uint256(uint8(signature[5])));
            r = (r << 8) | bytes32(uint256(uint8(signature[6])));
            r = (r << 8) | bytes32(uint256(uint8(signature[7])));
            r = (r << 8) | bytes32(uint256(uint8(signature[8])));
            r = (r << 8) | bytes32(uint256(uint8(signature[9])));
            r = (r << 8) | bytes32(uint256(uint8(signature[10])));
            r = (r << 8) | bytes32(uint256(uint8(signature[11])));
            r = (r << 8) | bytes32(uint256(uint8(signature[12])));
            r = (r << 8) | bytes32(uint256(uint8(signature[13])));
            r = (r << 8) | bytes32(uint256(uint8(signature[14])));
            r = (r << 8) | bytes32(uint256(uint8(signature[15])));
            r = (r << 8) | bytes32(uint256(uint8(signature[16])));
            r = (r << 8) | bytes32(uint256(uint8(signature[17])));
            r = (r << 8) | bytes32(uint256(uint8(signature[18])));
            r = (r << 8) | bytes32(uint256(uint8(signature[19])));
            r = (r << 8) | bytes32(uint256(uint8(signature[20])));
            r = (r << 8) | bytes32(uint256(uint8(signature[21])));
            r = (r << 8) | bytes32(uint256(uint8(signature[22])));
            r = (r << 8) | bytes32(uint256(uint8(signature[23])));
            r = (r << 8) | bytes32(uint256(uint8(signature[24])));
            r = (r << 8) | bytes32(uint256(uint8(signature[25])));
            r = (r << 8) | bytes32(uint256(uint8(signature[26])));
            r = (r << 8) | bytes32(uint256(uint8(signature[27])));
            r = (r << 8) | bytes32(uint256(uint8(signature[28])));
            r = (r << 8) | bytes32(uint256(uint8(signature[29])));
            r = (r << 8) | bytes32(uint256(uint8(signature[30])));
            r = (r << 8) | bytes32(uint256(uint8(signature[31])));

            s = bytes32(uint256(uint8(signature[32])));
            s = (s << 8) | bytes32(uint256(uint8(signature[33])));
            s = (s << 8) | bytes32(uint256(uint8(signature[34])));
            s = (s << 8) | bytes32(uint256(uint8(signature[35])));
            s = (s << 8) | bytes32(uint256(uint8(signature[36])));
            s = (s << 8) | bytes32(uint256(uint8(signature[37])));
            s = (s << 8) | bytes32(uint256(uint8(signature[38])));
            s = (s << 8) | bytes32(uint256(uint8(signature[39])));
            s = (s << 8) | bytes32(uint256(uint8(signature[40])));
            s = (s << 8) | bytes32(uint256(uint8(signature[41])));
            s = (s << 8) | bytes32(uint256(uint8(signature[42])));
            s = (s << 8) | bytes32(uint256(uint8(signature[43])));
            s = (s << 8) | bytes32(uint256(uint8(signature[44])));
            s = (s << 8) | bytes32(uint256(uint8(signature[45])));
            s = (s << 8) | bytes32(uint256(uint8(signature[46])));
            s = (s << 8) | bytes32(uint256(uint8(signature[47])));
            s = (s << 8) | bytes32(uint256(uint8(signature[48])));
            s = (s << 8) | bytes32(uint256(uint8(signature[49])));
            s = (s << 8) | bytes32(uint256(uint8(signature[50])));
            s = (s << 8) | bytes32(uint256(uint8(signature[51])));
            s = (s << 8) | bytes32(uint256(uint8(signature[52])));
            s = (s << 8) | bytes32(uint256(uint8(signature[53])));
            s = (s << 8) | bytes32(uint256(uint8(signature[54])));
            s = (s << 8) | bytes32(uint256(uint8(signature[55])));
            s = (s << 8) | bytes32(uint256(uint8(signature[56])));
            s = (s << 8) | bytes32(uint256(uint8(signature[57])));
            s = (s << 8) | bytes32(uint256(uint8(signature[58])));
            s = (s << 8) | bytes32(uint256(uint8(signature[59])));
            s = (s << 8) | bytes32(uint256(uint8(signature[60])));
            s = (s << 8) | bytes32(uint256(uint8(signature[61])));
            s = (s << 8) | bytes32(uint256(uint8(signature[62])));
            s = (s << 8) | bytes32(uint256(uint8(signature[63])));

            v = uint8(signature[64]);
        } else if (signature.length == 64) {
            bytes32 vs;
            vs = bytes32(uint256(uint8(signature[32])));
            vs = (vs << 8) | bytes32(uint256(uint8(signature[33])));
            vs = (vs << 8) | bytes32(uint256(uint8(signature[34])));
            vs = (vs << 8) | bytes32(uint256(uint8(signature[35])));
            vs = (vs << 8) | bytes32(uint256(uint8(signature[36])));
            vs = (vs << 8) | bytes32(uint256(uint8(signature[37])));
            vs = (vs << 8) | bytes32(uint256(uint8(signature[38])));
            vs = (vs << 8) | bytes32(uint256(uint8(signature[39])));
            vs = (vs << 8) | bytes32(uint256(uint8(signature[40])));
            vs = (vs << 8) | bytes32(uint256(uint8(signature[41])));
            vs = (vs << 8) | bytes32(uint256(uint8(signature[42])));
            vs = (vs << 8) | bytes32(uint256(uint8(signature[43])));
            vs = (vs << 8) | bytes32(uint256(uint8(signature[44])));
            vs = (vs << 8) | bytes32(uint256(uint8(signature[45])));
            vs = (vs << 8) | bytes32(uint256(uint8(signature[46])));
            vs = (vs << 8) | bytes32(uint256(uint8(signature[47])));
            vs = (vs << 8) | bytes32(uint256(uint8(signature[48])));
            vs = (vs << 8) | bytes32(uint256(uint8(signature[49])));
            vs = (vs << 8) | bytes32(uint256(uint8(signature[50])));
            vs = (vs << 8) | bytes32(uint256(uint8(signature[51])));
            vs = (vs << 8) | bytes32(uint256(uint8(signature[52])));
            vs = (vs << 8) | bytes32(uint256(uint8(signature[53])));
            vs = (vs << 8) | bytes32(uint256(uint8(signature[54])));
            vs = (vs << 8) | bytes32(uint256(uint8(signature[55])));
            vs = (vs << 8) | bytes32(uint256(uint8(signature[56])));
            vs = (vs << 8) | bytes32(uint256(uint8(signature[57])));
            vs = (vs << 8) | bytes32(uint256(uint8(signature[58])));
            vs = (vs << 8) | bytes32(uint256(uint8(signature[59])));
            vs = (vs << 8) | bytes32(uint256(uint8(signature[60])));
            vs = (vs << 8) | bytes32(uint256(uint8(signature[61])));
            vs = (vs << 8) | bytes32(uint256(uint8(signature[62])));
            vs = (vs << 8) | bytes32(uint256(uint8(signature[63])));

            r = bytes32(uint256(uint8(signature[0])));
            r = (r << 8) | bytes32(uint256(uint8(signature[1])));
            r = (r << 8) | bytes32(uint256(uint8(signature[2])));
            r = (r << 8) | bytes32(uint256(uint8(signature[3])));
            r = (r << 8) | bytes32(uint256(uint8(signature[4])));
            r = (r << 8) | bytes32(uint256(uint8(signature[5])));
            r = (r << 8) | bytes32(uint256(uint8(signature[6])));
            r = (r << 8) | bytes32(uint256(uint8(signature[7])));
            r = (r << 8) | bytes32(uint256(uint8(signature[8])));
            r = (r << 8) | bytes32(uint256(uint8(signature[9])));
            r = (r << 8) | bytes32(uint256(uint8(signature[10])));
            r = (r << 8) | bytes32(uint256(uint8(signature[11])));
            r = (r << 8) | bytes32(uint256(uint8(signature[12])));
            r = (r << 8) | bytes32(uint256(uint8(signature[13])));
            r = (r << 8) | bytes32(uint256(uint8(signature[14])));
            r = (r << 8) | bytes32(uint256(uint8(signature[15])));
            r = (r << 8) | bytes32(uint256(uint8(signature[16])));
            r = (r << 8) | bytes32(uint256(uint8(signature[17])));
            r = (r << 8) | bytes32(uint256(uint8(signature[18])));
            r = (r << 8) | bytes32(uint256(uint8(signature[19])));
            r = (r << 8) | bytes32(uint256(uint8(signature[20])));
            r = (r << 8) | bytes32(uint256(uint8(signature[21])));
            r = (r << 8) | bytes32(uint256(uint8(signature[22])));
            r = (r << 8) | bytes32(uint256(uint8(signature[23])));
            r = (r << 8) | bytes32(uint256(uint8(signature[24])));
            r = (r << 8) | bytes32(uint256(uint8(signature[25])));
            r = (r << 8) | bytes32(uint256(uint8(signature[26])));
            r = (r << 8) | bytes32(uint256(uint8(signature[27])));
            r = (r << 8) | bytes32(uint256(uint8(signature[28])));
            r = (r << 8) | bytes32(uint256(uint8(signature[29])));
            r = (r << 8) | bytes32(uint256(uint8(signature[30])));
            r = (r << 8) | bytes32(uint256(uint8(signature[31])));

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
            revert("ECDSAInvalidSignature");
        } else if (error == RecoverError.InvalidSignatureLength) {
            revert("ECDSAInvalidSignatureLength");
        } else if (error == RecoverError.InvalidSignatureS) {
            revert("ECDSAInvalidSignatureS");
        }
    }
}