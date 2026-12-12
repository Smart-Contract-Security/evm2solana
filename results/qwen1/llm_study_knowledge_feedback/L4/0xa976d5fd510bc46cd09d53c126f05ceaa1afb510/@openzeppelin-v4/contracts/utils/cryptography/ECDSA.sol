// SPDX-License-Identifier: MIT

library ECDSA {
    enum RecoverError {
        NoError,
        InvalidSignature,
        InvalidSignatureLength,
        InvalidSignatureS,
        InvalidSignatureV
    }

    function _throwError(RecoverError error) private pure {
        if (error == RecoverError.NoError) {
            return;
        } else if (error == RecoverError.InvalidSignature) {
            revert();
        } else if (error == RecoverError.InvalidSignatureLength) {
            revert();
        } else if (error == RecoverError.InvalidSignatureS) {
            revert();
        }
    }

    function tryRecover(bytes32 hash, bytes memory signature) internal pure returns (address, RecoverError) {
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
            return (address(0), RecoverError.InvalidSignatureLength);
        }
    }

    function recover(bytes32 hash, bytes memory signature) internal pure returns (address) {
        (address recovered, RecoverError error) = tryRecover(hash, signature);
        _throwError(error);
        return recovered;
    }

    function tryRecover(bytes32 hash, bytes32 r, bytes32 vs) internal pure returns (address, RecoverError) {
        bytes32 s = vs & bytes32(0x7fffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff);
        uint8 v = uint8((uint64(uint8(vs[0])) >> 7) + 27);
        return tryRecover(hash, v, r, s);
    }

    function recover(bytes32 hash, bytes32 r, bytes32 vs) internal pure returns (address) {
        (address recovered, RecoverError error) = tryRecover(hash, r, vs);
        _throwError(error);
        return recovered;
    }

    function tryRecover(bytes32 hash, uint8 v, bytes32 r, bytes32 s) internal pure returns (address, RecoverError) {
        // ecrecover is not available on Solana. Return invalid signature error.
        return (address(0), RecoverError.InvalidSignature);
    }

    function recover(bytes32 hash, uint8 v, bytes32 r, bytes32 s) internal pure returns (address) {
        (address recovered, RecoverError error) = tryRecover(hash, v, r, s);
        _throwError(error);
        return recovered;
    }

    function toEthSignedMessageHash(bytes32 hash) internal pure returns (bytes32 message) {
        bytes memory prefix = "\x19Ethereum Signed Message:\n32";
        bytes memory data = new bytes(60);
        for (uint64 i = 0; i < 28; i++) {
            data[i] = prefix[i];
        }
        for (uint64 i = 0; i < 32; i++) {
            data[28 + i] = hash[i];
        }
        message = sha256(data);
    }

    function toEthSignedMessageHash(bytes memory s) internal pure returns (bytes32) {
        bytes memory prefix = "\x19Ethereum Signed Message:\n";
        string memory lenStr = uintToString(s.length);
        bytes memory lenBytes = bytes(lenStr);
        bytes memory data = new bytes(prefix.length + lenBytes.length + s.length);
        uint64 offset = 0;
        for (uint64 i = 0; i < prefix.length; i++) {
            data[offset] = prefix[i];
            offset++;
        }
        for (uint64 i = 0; i < lenBytes.length; i++) {
            data[offset] = lenBytes[i];
            offset++;
        }
        for (uint64 i = 0; i < s.length; i++) {
            data[offset] = s[i];
            offset++;
        }
        return sha256(data);
    }

    function toTypedDataHash(bytes32 domainSeparator, bytes32 structHash) internal pure returns (bytes32 data) {
        bytes memory packed = new bytes(66);
        packed[0] = 0x19;
        packed[1] = 0x01;
        for (uint64 i = 0; i < 32; i++) {
            packed[2 + i] = domainSeparator[i];
        }
        for (uint64 i = 0; i < 32; i++) {
            packed[34 + i] = structHash[i];
        }
        data = sha256(packed);
    }

    function toDataWithIntendedValidatorHash(address validator, bytes memory data) internal pure returns (bytes32) {
        bytes memory packed = new bytes(2 + 32 + data.length);
        packed[0] = 0x19;
        packed[1] = 0x00;
        bytes memory valBytes = abi.encodePacked(validator);
        for (uint64 i = 0; i < 32; i++) {
            packed[2 + i] = valBytes[i];
        }
        for (uint64 i = 0; i < data.length; i++) {
            packed[34 + i] = data[i];
        }
        return sha256(packed);
    }

    function uintToString(uint64 value) private pure returns (string memory) {
        if (value == 0) {
            return "0";
        }
        uint64 temp = value;
        uint64 digits = 0;
        while (temp != 0) {
            digits++;
            temp /= 10;
        }
        bytes memory buffer = new bytes(digits);
        while (value != 0) {
            digits -= 1;
            buffer[digits] = bytes1(uint8(48 + (value % 10)));
            value /= 10;
        }
        return string(buffer);
    }
}