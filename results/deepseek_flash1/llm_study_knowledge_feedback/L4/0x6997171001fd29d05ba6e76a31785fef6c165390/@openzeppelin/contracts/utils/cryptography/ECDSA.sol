// SPDX-License-Identifier: MIT
// OpenZeppelin Contracts (last updated v5.1.0) (utils/cryptography/ECDSA.sol)

library ECDSA {
    enum RecoverError {
        NoError,
        InvalidSignature,
        InvalidSignatureLength,
        InvalidSignatureS
    }

    function tryRecover(
        bytes32 hash,
        bytes memory signature
    ) internal pure returns (address recovered, RecoverError err, bytes32 errArg) {
        if (signature.length == 65) {
            bytes32 r;
            bytes32 s;
            uint8 v;
            // Extract r, s, v from signature bytes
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

    function recover(bytes32 hash, bytes memory signature) internal pure returns (address) {
        (address recovered, RecoverError error, bytes32 errorArg) = tryRecover(hash, signature);
        _throwError(error, errorArg);
        return recovered;
    }

    function tryRecover(
        bytes32 hash,
        bytes32 r,
        bytes32 vs
    ) internal pure returns (address recovered, RecoverError err, bytes32 errArg) {
        unchecked {
            bytes32 s = vs & bytes32(0x7fffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff);
            uint8 v = uint8((uint256(vs) >> 255) + 27);
            return tryRecover(hash, v, r, s);
        }
    }

    function recover(bytes32 hash, bytes32 r, bytes32 vs) internal pure returns (address) {
        (address recovered, RecoverError error, bytes32 errorArg) = tryRecover(hash, r, vs);
        _throwError(error, errorArg);
        return recovered;
    }

    function tryRecover(
        bytes32 hash,
        uint8 v,
        bytes32 r,
        bytes32 s
    ) internal pure returns (address recovered, RecoverError err, bytes32 errArg) {
        if (uint256(s) > 0x7FFFFFFFFFFFFFFFFFFFFFFFFFFFFFFF5D576E7357A4501DDFE92F46681B20A0) {
            return (address(0), RecoverError.InvalidSignatureS, s);
        }

        // On Solana, ecrecover is not available. This function will always return an error.
        // The actual signature verification must be done using Solana's ed25519 instruction.
        return (address(0), RecoverError.InvalidSignature, bytes32(0));
    }

    function recover(bytes32 hash, uint8 v, bytes32 r, bytes32 s) internal pure returns (address) {
        (address recovered, RecoverError error, bytes32 errorArg) = tryRecover(hash, v, r, s);
        _throwError(error, errorArg);
        return recovered;
    }

    function _throwError(RecoverError error, bytes32 errorArg) private pure {
        if (error == RecoverError.NoError) {
            return;
        } else if (error == RecoverError.InvalidSignature) {
            revert("ECDSA: invalid signature");
        } else if (error == RecoverError.InvalidSignatureLength) {
            revert("ECDSA: invalid signature length");
        } else if (error == RecoverError.InvalidSignatureS) {
            revert("ECDSA: invalid signature 's' value");
        }
    }
}