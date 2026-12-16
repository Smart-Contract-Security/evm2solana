// SPDX-License-Identifier: MIT
// OpenZeppelin Contracts (last updated v5.6.0) (utils/cryptography/ECDSA.sol)
// Ported for Solana via Solang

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
            for (uint64 i = 0; i < 32; i++) {
                r[i] = signature[i];
            }
            for (uint64 i = 0; i < 32; i++) {
                s[i] = signature[32 + i];
            }
            v = uint8(signature[64]);
            return tryRecover(hash, v, r, s);
        } else {
            return (address(0), RecoverError.InvalidSignatureLength, bytes32(uint256(signature.length)));
        }
    }

    function tryRecoverCalldata(
        bytes32 hash,
        bytes calldata signature
    ) internal pure returns (address recovered, RecoverError err, bytes32 errArg) {
        if (signature.length == 65) {
            bytes32 r;
            bytes32 s;
            uint8 v;
            for (uint64 i = 0; i < 32; i++) {
                r[i] = signature[i];
            }
            for (uint64 i = 0; i < 32; i++) {
                s[i] = signature[32 + i];
            }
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

    function recoverCalldata(bytes32 hash, bytes calldata signature) internal pure returns (address) {
        (address recovered, RecoverError error, bytes32 errorArg) = tryRecoverCalldata(hash, signature);
        _throwError(error, errorArg);
        return recovered;
    }

    function tryRecover(
        bytes32 hash,
        bytes32 r,
        bytes32 vs
    ) internal pure returns (address recovered, RecoverError err, bytes32 errArg) {
        bytes32 s;
        for (uint64 i = 0; i < 32; i++) {
            s[i] = vs[i] & bytes32(0x7fffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff)[i];
        }
        uint8 v = uint8((uint256(vs) >> 255) + 27);
        return tryRecover(hash, v, r, s);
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

        // ecrecover is not available on Solana.
        // Signature recovery must be handled off-chain or via a Solana program using Ed25519.
        return (address(0), RecoverError.InvalidSignature, bytes32(0));
    }

    function recover(bytes32 hash, uint8 v, bytes32 r, bytes32 s) internal pure returns (address) {
        (address recovered, RecoverError error, bytes32 errorArg) = tryRecover(hash, v, r, s);
        _throwError(error, errorArg);
        return recovered;
    }

    function parse(bytes memory signature) internal pure returns (uint8 v, bytes32 r, bytes32 s) {
        if (signature.length == 65) {
            for (uint64 i = 0; i < 32; i++) {
                r[i] = signature[i];
            }
            for (uint64 i = 0; i < 32; i++) {
                s[i] = signature[32 + i];
            }
            v = uint8(signature[64]);
        } else if (signature.length == 64) {
            bytes32 vs;
            for (uint64 i = 0; i < 32; i++) {
                r[i] = signature[i];
            }
            for (uint64 i = 0; i < 32; i++) {
                vs[i] = signature[32 + i];
            }
            for (uint64 i = 0; i < 32; i++) {
                s[i] = vs[i] & bytes32(0x7fffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff)[i];
            }
            v = uint8((uint256(vs) >> 255) + 27);
        } else {
            v = 0;
        }
    }

    function parseCalldata(bytes calldata signature) internal pure returns (uint8 v, bytes32 r, bytes32 s) {
        if (signature.length == 65) {
            for (uint64 i = 0; i < 32; i++) {
                r[i] = signature[i];
            }
            for (uint64 i = 0; i < 32; i++) {
                s[i] = signature[32 + i];
            }
            v = uint8(signature[64]);
        } else if (signature.length == 64) {
            bytes32 vs;
            for (uint64 i = 0; i < 32; i++) {
                r[i] = signature[i];
            }
            for (uint64 i = 0; i < 32; i++) {
                vs[i] = signature[32 + i];
            }
            for (uint64 i = 0; i < 32; i++) {
                s[i] = vs[i] & bytes32(0x7fffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff)[i];
            }
            v = uint8((uint256(vs) >> 255) + 27);
        } else {
            v = 0;
        }
    }

    function _throwError(RecoverError error, bytes32 errorArg) private pure {
        if (error == RecoverError.NoError) {
            return;
        } else if (error == RecoverError.InvalidSignature) {
            revert("ECDSAInvalidSignature");
        } else if (error == RecoverError.InvalidSignatureLength) {
            revert("ECDSAInvalidSignatureLength");
        } else if (error == RecoverError.InvalidSignatureS) {
            revert("ECDSAInvalidSignatureS");
        }
    }
}