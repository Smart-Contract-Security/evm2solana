// SPDX-License-Identifier: MIT
// OpenZeppelin Contracts (last updated v4.9.0) (utils/cryptography/ECDSA.sol)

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

        // ecrecover is not available on Solana
        // Return invalid signature error
        return (address(0), RecoverError.InvalidSignature);
    }

    function recover(bytes32 hash, uint8 v, bytes32 r, bytes32 s) internal pure returns (address) {
        (address recovered, RecoverError error) = tryRecover(hash, v, r, s);
        _throwError(error);
        return recovered;
    }

    function toEthSignedMessageHash(bytes32 hash) internal pure returns (bytes32 message) {
        // keccak256 is not available on Solana
        // Use sha256 instead
        bytes memory prefix = "\x19Ethereum Signed Message:\n32";
        bytes memory data = new bytes(prefix.length + 32);
        for (uint i = 0; i < prefix.length; i++) {
            data[i] = prefix[i];
        }
        for (uint i = 0; i < 32; i++) {
            data[prefix.length + i] = hash[i];
        }
        message = sha256(data);
    }

    function toEthSignedMessageHash(bytes memory s) internal pure returns (bytes32) {
        bytes memory prefix = "\x19Ethereum Signed Message:\n";
        bytes memory lenStr = bytes(_toString(s.length));
        bytes memory data = new bytes(prefix.length + lenStr.length + s.length);
        uint pos = 0;
        for (uint i = 0; i < prefix.length; i++) {
            data[pos++] = prefix[i];
        }
        for (uint i = 0; i < lenStr.length; i++) {
            data[pos++] = lenStr[i];
        }
        for (uint i = 0; i < s.length; i++) {
            data[pos++] = s[i];
        }
        return sha256(data);
    }

    function toTypedDataHash(bytes32 domainSeparator, bytes32 structHash) internal pure returns (bytes32 data) {
        bytes memory prefix = "\x19\x01";
        bytes memory combined = new bytes(prefix.length + 64);
        combined[0] = prefix[0];
        combined[1] = prefix[1];
        for (uint i = 0; i < 32; i++) {
            combined[2 + i] = domainSeparator[i];
        }
        for (uint i = 0; i < 32; i++) {
            combined[34 + i] = structHash[i];
        }
        data = sha256(combined);
    }

    function toDataWithIntendedValidatorHash(address validator, bytes memory data) internal pure returns (bytes32) {
        bytes memory prefix = "\x19\x00";
        bytes memory combined = new bytes(prefix.length + 32 + data.length);
        combined[0] = prefix[0];
        combined[1] = prefix[1];
        for (uint i = 0; i < 32; i++) {
            combined[2 + i] = validator[i];
        }
        for (uint i = 0; i < data.length; i++) {
            combined[34 + i] = data[i];
        }
        return sha256(combined);
    }

    function _toString(uint256 value) private pure returns (string memory) {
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