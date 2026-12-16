// SPDX-License-Identifier: MIT
// OpenZeppelin Contracts (last updated v4.9.0) (utils/cryptography/ECDSA.sol)

pragma solidity ^0.8.0;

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
            revert("ECDSA: invalid signature");
        } else if (error == RecoverError.InvalidSignatureLength) {
            revert("ECDSA: invalid signature length");
        } else if (error == RecoverError.InvalidSignatureS) {
            revert("ECDSA: invalid signature 's' value");
        }
    }

    function tryRecover(bytes32 hash, bytes memory signature) internal pure returns (address, RecoverError) {
        if (signature.length == 65) {
            bytes32 r;
            bytes32 s;
            uint8 v;
            // Extract r, s, v from signature bytes
            bytes memory sig = signature;
            r = bytes32(sig[0]);
            r = (r << 8) | bytes32(sig[1]);
            r = (r << 8) | bytes32(sig[2]);
            r = (r << 8) | bytes32(sig[3]);
            r = (r << 8) | bytes32(sig[4]);
            r = (r << 8) | bytes32(sig[5]);
            r = (r << 8) | bytes32(sig[6]);
            r = (r << 8) | bytes32(sig[7]);
            r = (r << 8) | bytes32(sig[8]);
            r = (r << 8) | bytes32(sig[9]);
            r = (r << 8) | bytes32(sig[10]);
            r = (r << 8) | bytes32(sig[11]);
            r = (r << 8) | bytes32(sig[12]);
            r = (r << 8) | bytes32(sig[13]);
            r = (r << 8) | bytes32(sig[14]);
            r = (r << 8) | bytes32(sig[15]);
            r = (r << 8) | bytes32(sig[16]);
            r = (r << 8) | bytes32(sig[17]);
            r = (r << 8) | bytes32(sig[18]);
            r = (r << 8) | bytes32(sig[19]);
            r = (r << 8) | bytes32(sig[20]);
            r = (r << 8) | bytes32(sig[21]);
            r = (r << 8) | bytes32(sig[22]);
            r = (r << 8) | bytes32(sig[23]);
            r = (r << 8) | bytes32(sig[24]);
            r = (r << 8) | bytes32(sig[25]);
            r = (r << 8) | bytes32(sig[26]);
            r = (r << 8) | bytes32(sig[27]);
            r = (r << 8) | bytes32(sig[28]);
            r = (r << 8) | bytes32(sig[29]);
            r = (r << 8) | bytes32(sig[30]);
            r = (r << 8) | bytes32(sig[31]);
            
            s = bytes32(sig[32]);
            s = (s << 8) | bytes32(sig[33]);
            s = (s << 8) | bytes32(sig[34]);
            s = (s << 8) | bytes32(sig[35]);
            s = (s << 8) | bytes32(sig[36]);
            s = (s << 8) | bytes32(sig[37]);
            s = (s << 8) | bytes32(sig[38]);
            s = (s << 8) | bytes32(sig[39]);
            s = (s << 8) | bytes32(sig[40]);
            s = (s << 8) | bytes32(sig[41]);
            s = (s << 8) | bytes32(sig[42]);
            s = (s << 8) | bytes32(sig[43]);
            s = (s << 8) | bytes32(sig[44]);
            s = (s << 8) | bytes32(sig[45]);
            s = (s << 8) | bytes32(sig[46]);
            s = (s << 8) | bytes32(sig[47]);
            s = (s << 8) | bytes32(sig[48]);
            s = (s << 8) | bytes32(sig[49]);
            s = (s << 8) | bytes32(sig[50]);
            s = (s << 8) | bytes32(sig[51]);
            s = (s << 8) | bytes32(sig[52]);
            s = (s << 8) | bytes32(sig[53]);
            s = (s << 8) | bytes32(sig[54]);
            s = (s << 8) | bytes32(sig[55]);
            s = (s << 8) | bytes32(sig[56]);
            s = (s << 8) | bytes32(sig[57]);
            s = (s << 8) | bytes32(sig[58]);
            s = (s << 8) | bytes32(sig[59]);
            s = (s << 8) | bytes32(sig[60]);
            s = (s << 8) | bytes32(sig[61]);
            s = (s << 8) | bytes32(sig[62]);
            s = (s << 8) | bytes32(sig[63]);
            
            v = uint8(sig[64]);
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
        uint8 v = uint8((uint256(vs) >> 255) + 27);
        return tryRecover(hash, v, r, s);
    }

    function recover(bytes32 hash, bytes32 r, bytes32 vs) internal pure returns (address) {
        (address recovered, RecoverError error) = tryRecover(hash, r, vs);
        _throwError(error);
        return recovered;
    }

    function tryRecover(bytes32 hash, uint8 v, bytes32 r, bytes32 s) internal pure returns (address, RecoverError) {
        if (uint256(s) > 0x7FFFFFFFFFFFFFFFFFFFFFFFFFFFFFFF5D576E7357A4501DDFE92F46681B20A0) {
            return (address(0), RecoverError.InvalidSignatureS);
        }

        // ecrecover is not available on Solana; return invalid signature
        return (address(0), RecoverError.InvalidSignature);
    }

    function recover(bytes32 hash, uint8 v, bytes32 r, bytes32 s) internal pure returns (address) {
        (address recovered, RecoverError error) = tryRecover(hash, v, r, s);
        _throwError(error);
        return recovered;
    }

    function toEthSignedMessageHash(bytes32 hash) internal pure returns (bytes32 message) {
        // Construct the Ethereum signed message prefix
        bytes memory prefix = "\x19Ethereum Signed Message:\n32";
        message = keccak256(abi.encodePacked(prefix, hash));
    }

    function toEthSignedMessageHash(bytes memory s) internal pure returns (bytes32) {
        // Convert length to string manually
        bytes memory lenStr = _toString(s.length);
        return keccak256(abi.encodePacked("\x19Ethereum Signed Message:\n", lenStr, s));
    }

    function toTypedDataHash(bytes32 domainSeparator, bytes32 structHash) internal pure returns (bytes32 data) {
        data = keccak256(abi.encodePacked("\x19\x01", domainSeparator, structHash));
    }

    function toDataWithIntendedValidatorHash(address validator, bytes memory data) internal pure returns (bytes32) {
        return keccak256(abi.encodePacked("\x19\x00", validator, data));
    }

    function _toString(uint256 value) private pure returns (bytes memory) {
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
        return buffer;
    }
}