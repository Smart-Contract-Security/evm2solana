// SPDX-License-Identifier: MIT
// OpenZeppelin Contracts (last updated v4.8.0) (utils/cryptography/ECDSA.sol)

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
        InvalidSignatureS,
        InvalidSignatureV // Deprecated in v4.8
    }

    function _throwError(RecoverError error) private pure {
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

    /**
     * @dev Returns the address that signed a hashed message (`hash`) with
     * `signature` or error string. This address can then be used for verification purposes.
     *
     * The `ecrecover` EVM opcode allows for malleable (non-unique) signatures:
     * this function rejects them by requiring the `s` value to be in the lower
     * half order, and the `v` value to be either 27 or 28.
     *
     * IMPORTANT: `hash` _must_ be the result of a hash operation for the
     * verification to be secure: it is possible to craft signatures that
     * recover to arbitrary addresses for non-hashed data. A safe way to ensure
     * this is by receiving a hash of the original message (which may otherwise
     * be too long), and then calling {toEthSignedMessageHash} on it.
     *
     * Documentation for signature generation:
     * - with https://web3js.readthedocs.io/en/v1.3.4/web3-eth-accounts.html#sign[Web3.js]
     * - with https://docs.ethers.io/v5/api/signer/#Signer-signMessage[ethers]
     *
     * _Available since v4.3._
     */
    function tryRecover(bytes32 hash, bytes memory signature) internal pure returns (address, RecoverError) {
        if (signature.length == 65) {
            bytes32 r;
            bytes32 s;
            uint8 v;
            // Extract r, s, v from signature bytes
            // signature is 65 bytes: r (32 bytes) | s (32 bytes) | v (1 byte)
            bytes memory sig = signature;
            r = bytes32(uint256(uint8(sig[0]))) << 248;
            r |= bytes32(uint256(uint8(sig[1]))) << 240;
            r |= bytes32(uint256(uint8(sig[2]))) << 232;
            r |= bytes32(uint256(uint8(sig[3]))) << 224;
            r |= bytes32(uint256(uint8(sig[4]))) << 216;
            r |= bytes32(uint256(uint8(sig[5]))) << 208;
            r |= bytes32(uint256(uint8(sig[6]))) << 200;
            r |= bytes32(uint256(uint8(sig[7]))) << 192;
            r |= bytes32(uint256(uint8(sig[8]))) << 184;
            r |= bytes32(uint256(uint8(sig[9]))) << 176;
            r |= bytes32(uint256(uint8(sig[10]))) << 168;
            r |= bytes32(uint256(uint8(sig[11]))) << 160;
            r |= bytes32(uint256(uint8(sig[12]))) << 152;
            r |= bytes32(uint256(uint8(sig[13]))) << 144;
            r |= bytes32(uint256(uint8(sig[14]))) << 136;
            r |= bytes32(uint256(uint8(sig[15]))) << 128;
            r |= bytes32(uint256(uint8(sig[16]))) << 120;
            r |= bytes32(uint256(uint8(sig[17]))) << 112;
            r |= bytes32(uint256(uint8(sig[18]))) << 104;
            r |= bytes32(uint256(uint8(sig[19]))) << 96;
            r |= bytes32(uint256(uint8(sig[20]))) << 88;
            r |= bytes32(uint256(uint8(sig[21]))) << 80;
            r |= bytes32(uint256(uint8(sig[22]))) << 72;
            r |= bytes32(uint256(uint8(sig[23]))) << 64;
            r |= bytes32(uint256(uint8(sig[24]))) << 56;
            r |= bytes32(uint256(uint8(sig[25]))) << 48;
            r |= bytes32(uint256(uint8(sig[26]))) << 40;
            r |= bytes32(uint256(uint8(sig[27]))) << 32;
            r |= bytes32(uint256(uint8(sig[28]))) << 24;
            r |= bytes32(uint256(uint8(sig[29]))) << 16;
            r |= bytes32(uint256(uint8(sig[30]))) << 8;
            r |= bytes32(uint256(uint8(sig[31])));

            s = bytes32(uint256(uint8(sig[32]))) << 248;
            s |= bytes32(uint256(uint8(sig[33]))) << 240;
            s |= bytes32(uint256(uint8(sig[34]))) << 232;
            s |= bytes32(uint256(uint8(sig[35]))) << 224;
            s |= bytes32(uint256(uint8(sig[36]))) << 216;
            s |= bytes32(uint256(uint8(sig[37]))) << 208;
            s |= bytes32(uint256(uint8(sig[38]))) << 200;
            s |= bytes32(uint256(uint8(sig[39]))) << 192;
            s |= bytes32(uint256(uint8(sig[40]))) << 184;
            s |= bytes32(uint256(uint8(sig[41]))) << 176;
            s |= bytes32(uint256(uint8(sig[42]))) << 168;
            s |= bytes32(uint256(uint8(sig[43]))) << 160;
            s |= bytes32(uint256(uint8(sig[44]))) << 152;
            s |= bytes32(uint256(uint8(sig[45]))) << 144;
            s |= bytes32(uint256(uint8(sig[46]))) << 136;
            s |= bytes32(uint256(uint8(sig[47]))) << 128;
            s |= bytes32(uint256(uint8(sig[48]))) << 120;
            s |= bytes32(uint256(uint8(sig[49]))) << 112;
            s |= bytes32(uint256(uint8(sig[50]))) << 104;
            s |= bytes32(uint256(uint8(sig[51]))) << 96;
            s |= bytes32(uint256(uint8(sig[52]))) << 88;
            s |= bytes32(uint256(uint8(sig[53]))) << 80;
            s |= bytes32(uint256(uint8(sig[54]))) << 72;
            s |= bytes32(uint256(uint8(sig[55]))) << 64;
            s |= bytes32(uint256(uint8(sig[56]))) << 56;
            s |= bytes32(uint256(uint8(sig[57]))) << 48;
            s |= bytes32(uint256(uint8(sig[58]))) << 40;
            s |= bytes32(uint256(uint8(sig[59]))) << 32;
            s |= bytes32(uint256(uint8(sig[60]))) << 24;
            s |= bytes32(uint256(uint8(sig[61]))) << 16;
            s |= bytes32(uint256(uint8(sig[62]))) << 8;
            s |= bytes32(uint256(uint8(sig[63])));

            v = uint8(sig[64]);

            return tryRecover(hash, v, r, s);
        } else {
            return (address(0), RecoverError.InvalidSignatureLength);
        }
    }

    /**
     * @dev Returns the address that signed a hashed message (`hash`) with
     * `signature`. This address can then be used for verification purposes.
     *
     * The `ecrecover` EVM opcode allows for malleable (non-unique) signatures:
     * this function rejects them by requiring the `s` value to be in the lower
     * half order, and the `v` value to be either 27 or 28.
     *
     * IMPORTANT: `hash` _must_ be the result of a hash operation for the
     * verification to be secure: it is possible to craft signatures that
     * recover to arbitrary addresses for non-hashed data. A safe way to ensure
     * this is by receiving a hash of the original message (which may otherwise
     * be too long), and then calling {toEthSignedMessageHash} on it.
     */
    function recover(bytes32 hash, bytes memory signature) internal pure returns (address) {
        (address recovered, RecoverError error) = tryRecover(hash, signature);
        _throwError(error);
        return recovered;
    }

    /**
     * @dev Overload of {ECDSA-tryRecover} that receives the `r` and `vs` short-signature fields separately.
     *
     * See https://eips.ethereum.org/EIPS/eip-2098[EIP-2098 short signatures]
     *
     * _Available since v4.3._
     */
    function tryRecover(
        bytes32 hash,
        bytes32 r,
        bytes32 vs
    ) internal pure returns (address, RecoverError) {
        bytes32 s = vs & bytes32(0x7fffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff);
        uint8 v = uint8((uint256(vs) >> 255) + 27);
        return tryRecover(hash, v, r, s);
    }

    /**
     * @dev Overload of {ECDSA-recover} that receives the `r and `vs` short-signature fields separately.
     *
     * _Available since v4.2._
     */
    function recover(
        bytes32 hash,
        bytes32 r,
        bytes32 vs
    ) internal pure returns (address) {
        (address recovered, RecoverError error) = tryRecover(hash, r, vs);
        _throwError(error);
        return recovered;
    }

    /**
     * @dev Overload of {ECDSA-tryRecover} that receives the `v`,
     * `r` and `s` signature fields separately.
     *
     * _Available since v4.3._
     */
    function tryRecover(
        bytes32 hash,
        uint8 v,
        bytes32 r,
        bytes32 s
    ) internal pure returns (address, RecoverError) {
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
            return (address(0), RecoverError.InvalidSignatureS);
        }

        // If the signature is valid (and not malleable), return the signer address
        // Note: ecrecover is not available on Solana. This function will always return an error.
        return (address(0), RecoverError.InvalidSignature);
    }

    /**
     * @dev Overload of {ECDSA-recover} that receives the `v`,
     * `r` and `s` signature fields separately.
     */
    function recover(
        bytes32 hash,
        uint8 v,
        bytes32 r,
        bytes32 s
    ) internal pure returns (address) {
        (address recovered, RecoverError error) = tryRecover(hash, v, r, s);
        _throwError(error);
        return recovered;
    }

    /**
     * @dev Returns an Ethereum Signed Message, created from a `hash`. This
     * produces hash corresponding to the one signed with the
     * https://eth.wiki/json-rpc/API#eth_sign[`eth_sign`]
     * JSON-RPC method as part of EIP-191.
     *
     * See {recover}.
     */
    function toEthSignedMessageHash(bytes32 hash) internal pure returns (bytes32) {
        // 32 is the length in bytes of hash,
        // enforced by the type signature above
        return keccak256(abi.encodePacked("\x19Ethereum Signed Message:\n32", hash));
    }

    /**
     * @dev Returns an Ethereum Signed Message, created from `s`. This
     * produces hash corresponding to the one signed with the
     * https://eth.wiki/json-rpc/API#eth_sign[`eth_sign`]
     * JSON-RPC method as part of EIP-191.
     *
     * See {recover}.
     */
    function toEthSignedMessageHash(bytes memory s) internal pure returns (bytes32) {
        return keccak256(abi.encodePacked("\x19Ethereum Signed Message:\n", _toString(s.length), s));
    }

    /**
     * @dev Returns an Ethereum Signed Typed Data, created from a
     * `domainSeparator` and a `structHash`. This produces hash corresponding
     * to the one signed with the
     * https://eips.ethereum.org/EIPS/eip-712[`eth_signTypedData`]
     * JSON-RPC method as part of EIP-712.
     *
     * See {recover}.
     */
    function toTypedDataHash(bytes32 domainSeparator, bytes32 structHash) internal pure returns (bytes32) {
        return keccak256(abi.encodePacked("\x19\x01", domainSeparator, structHash));
    }

    /**
     * @dev Converts a uint256 to its ASCII string decimal representation.
     */
    function _toString(uint256 value) internal pure returns (string memory) {
        if (value == 0) {
            return "0";
        }
        uint256 temp = value;
        uint256 digits;
        while (temp != 0) {
            digits++;
            temp /= 10;
        }
        bytes memory buffer = new bytes(digits);
        while (value != 0) {
            digits -= 1;
            buffer[digits] = bytes1(uint8(48 + uint256(value % 10)));
            value /= 10;
        }
        return string(buffer);
    }
}