// SPDX-License-Identifier: MIT
// OpenZeppelin Contracts (last updated v5.6.0) (utils/cryptography/ECDSA.sol)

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
            // Extract r, s, v from the signature bytes
            bytes memory sig = signature;
            r = bytes32(readBytes32(sig, 0));
            s = bytes32(readBytes32(sig, 32));
            v = uint8(readByte(sig, 64));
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
            // Extract r, s, v from the signature bytes
            bytes memory sig = signature;
            r = bytes32(readBytes32(sig, 0));
            s = bytes32(readBytes32(sig, 32));
            v = uint8(readByte(sig, 64));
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

    function parse(bytes memory signature) internal pure returns (uint8 v, bytes32 r, bytes32 s) {
        if (signature.length == 65) {
            bytes memory sig = signature;
            r = bytes32(readBytes32(sig, 0));
            s = bytes32(readBytes32(sig, 32));
            v = uint8(readByte(sig, 64));
        } else if (signature.length == 64) {
            bytes memory sig = signature;
            bytes32 vs;
            vs = bytes32(readBytes32(sig, 32));
            r = bytes32(readBytes32(sig, 0));
            s = vs & bytes32(0x7fffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff);
            v = uint8((uint256(vs) >> 255) + 27);
        } else {
            r = 0;
            s = 0;
            v = 0;
        }
    }

    function parseCalldata(bytes calldata signature) internal pure returns (uint8 v, bytes32 r, bytes32 s) {
        if (signature.length == 65) {
            bytes memory sig = signature;
            r = bytes32(readBytes32(sig, 0));
            s = bytes32(readBytes32(sig, 32));
            v = uint8(readByte(sig, 64));
        } else if (signature.length == 64) {
            bytes memory sig = signature;
            bytes32 vs;
            vs = bytes32(readBytes32(sig, 32));
            r = bytes32(readBytes32(sig, 0));
            s = vs & bytes32(0x7fffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff);
            v = uint8((uint256(vs) >> 255) + 27);
        } else {
            r = 0;
            s = 0;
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

    // Helper functions to read bytes from a bytes array without using slices
    function readBytes32(bytes memory data, uint256 offset) private pure returns (bytes32 result) {
        require(offset + 32 <= data.length, "out of bounds");
        bytes memory slice = new bytes(32);
        for (uint256 i = 0; i < 32; i++) {
            slice[i] = data[offset + i];
        }
        result = bytes32(slice);
    }

    function readByte(bytes memory data, uint256 offset) private pure returns (bytes1 result) {
        require(offset < data.length, "out of bounds");
        result = data[offset];
    }
}