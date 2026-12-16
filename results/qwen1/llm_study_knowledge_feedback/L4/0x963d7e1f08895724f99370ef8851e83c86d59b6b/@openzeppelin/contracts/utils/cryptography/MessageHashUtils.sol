// SPDX-License-Identifier: MIT
// OpenZeppelin Contracts (last updated v5.6.0) (utils/cryptography/MessageHashUtils.sol)

library MessageHashUtils {
    function toEthSignedMessageHash(bytes32 messageHash) internal pure returns (bytes32 digest) {
        bytes memory prefix = "\x19Ethereum Signed Message:\n32";
        bytes memory data = new bytes(60);
        for (uint64 i = 0; i < 28; i++) {
            data[i] = prefix[i];
        }
        for (uint64 i = 0; i < 32; i++) {
            data[28 + i] = messageHash[i];
        }
        digest = keccak256(data);
    }

    function toEthSignedMessageHash(bytes memory message) internal pure returns (bytes32) {
        bytes memory prefix = "\x19Ethereum Signed Message:\n";
        bytes memory lenStr = bytes(uintToString(message.length));
        bytes memory data = new bytes(prefix.length + lenStr.length + message.length);
        uint64 offset = 0;
        for (uint64 i = 0; i < prefix.length; i++) {
            data[offset++] = prefix[i];
        }
        for (uint64 i = 0; i < lenStr.length; i++) {
            data[offset++] = lenStr[i];
        }
        for (uint64 i = 0; i < message.length; i++) {
            data[offset++] = message[i];
        }
        return keccak256(data);
    }

    function toDataWithIntendedValidatorHash(address validator, bytes memory data) internal pure returns (bytes32) {
        bytes memory result = new bytes(2 + 32 + data.length);
        result[0] = hex"19";
        result[1] = hex"00";
        for (uint64 i = 0; i < 32; i++) {
            result[2 + i] = validator[i];
        }
        for (uint64 i = 0; i < data.length; i++) {
            result[34 + i] = data[i];
        }
        return keccak256(result);
    }

    function toDataWithIntendedValidatorHash(
        address validator,
        bytes32 messageHash
    ) internal pure returns (bytes32 digest) {
        bytes memory data = new bytes(54);
        data[0] = hex"19";
        data[1] = hex"00";
        for (uint64 i = 0; i < 32; i++) {
            data[2 + i] = validator[i];
        }
        for (uint64 i = 0; i < 32; i++) {
            data[34 + i] = messageHash[i];
        }
        // Note: EVM version hashes 54 bytes (2 + 20 + 32), Solana address is 32 bytes so we hash 66 bytes
        digest = keccak256(data);
    }

    function toTypedDataHash(bytes32 domainSeparator, bytes32 structHash) internal pure returns (bytes32 digest) {
        bytes memory data = new bytes(66);
        data[0] = hex"19";
        data[1] = hex"01";
        for (uint64 i = 0; i < 32; i++) {
            data[2 + i] = domainSeparator[i];
        }
        for (uint64 i = 0; i < 32; i++) {
            data[34 + i] = structHash[i];
        }
        digest = keccak256(data);
    }

    function toDomainSeparator(
        bytes1 fields,
        string memory name,
        string memory version,
        uint64 chainId,
        address verifyingContract,
        bytes32 salt
    ) internal pure returns (bytes32 hash) {
        return
            toDomainSeparator(
                fields,
                keccak256(bytes(name)),
                keccak256(bytes(version)),
                chainId,
                verifyingContract,
                salt
            );
    }

    function toDomainSeparator(
        bytes1 fields,
        bytes32 nameHash,
        bytes32 versionHash,
        uint64 chainId,
        address verifyingContract,
        bytes32 salt
    ) internal pure returns (bytes32 hash) {
        bytes32 domainTypeHash = toDomainTypeHash(fields);

        bytes memory data = new bytes(32 + 5 * 32);
        uint64 offset = 0;

        for (uint64 i = 0; i < 32; i++) {
            data[offset++] = domainTypeHash[i];
        }

        if (fields & 0x01 != 0) {
            for (uint64 i = 0; i < 32; i++) {
                data[offset++] = nameHash[i];
            }
        }
        if (fields & 0x02 != 0) {
            for (uint64 i = 0; i < 32; i++) {
                data[offset++] = versionHash[i];
            }
        }
        if (fields & 0x04 != 0) {
            bytes memory chainIdBytes = abi.encode(chainId);
            for (uint64 i = 0; i < 32; i++) {
                data[offset++] = chainIdBytes[i];
            }
        }
        if (fields & 0x08 != 0) {
            for (uint64 i = 0; i < 32; i++) {
                data[offset++] = verifyingContract[i];
            }
        }
        if (fields & 0x10 != 0) {
            for (uint64 i = 0; i < 32; i++) {
                data[offset++] = salt[i];
            }
        }

        bytes memory trimmed = new bytes(offset);
        for (uint64 i = 0; i < offset; i++) {
            trimmed[i] = data[i];
        }
        hash = keccak256(trimmed);
    }

    function toDomainTypeHash(bytes1 fields) internal pure returns (bytes32 hash) {
        require(fields & 0x20 == 0);

        bytes memory part0 = "EIP712Domain(";
        bytes memory partName = "string name,";
        bytes memory partVersion = "string version,";
        bytes memory partChainId = "uint64 chainId,";
        bytes memory partVerifying = "address verifyingContract,";
        bytes memory partSalt = "bytes32 salt,";

        uint64 totalLen = uint64(part0.length);
        if (fields & 0x01 != 0) totalLen += uint64(partName.length);
        if (fields & 0x02 != 0) totalLen += uint64(partVersion.length);
        if (fields & 0x04 != 0) totalLen += uint64(partChainId.length);
        if (fields & 0x08 != 0) totalLen += uint64(partVerifying.length);
        if (fields & 0x10 != 0) totalLen += uint64(partSalt.length);
        if (fields & 0x1f != 0) totalLen -= 1;
        totalLen += 1;

        bytes memory data = new bytes(totalLen);
        uint64 offset = 0;

        for (uint64 i = 0; i < part0.length; i++) {
            data[offset++] = part0[i];
        }
        if (fields & 0x01 != 0) {
            for (uint64 i = 0; i < partName.length; i++) {
                data[offset++] = partName[i];
            }
        }
        if (fields & 0x02 != 0) {
            for (uint64 i = 0; i < partVersion.length; i++) {
                data[offset++] = partVersion[i];
            }
        }
        if (fields & 0x04 != 0) {
            for (uint64 i = 0; i < partChainId.length; i++) {
                data[offset++] = partChainId[i];
            }
        }
        if (fields & 0x08 != 0) {
            for (uint64 i = 0; i < partVerifying.length; i++) {
                data[offset++] = partVerifying[i];
            }
        }
        if (fields & 0x10 != 0) {
            for (uint64 i = 0; i < partSalt.length; i++) {
                data[offset++] = partSalt[i];
            }
        }
        if (fields & 0x1f != 0) {
            offset -= 1;
        }
        data[offset++] = 0x29;

        hash = keccak256(data);
    }

    function uintToString(uint64 value) private pure returns (string memory) {
        if (value == 0) {
            return "0";
        }
        uint64 temp = value;
        uint64 digits;
        while (temp != 0) {
            digits++;
            temp /= 10;
        }
        bytes memory buffer = new bytes(digits);
        while (value != 0) {
            digits -= 1;
            buffer[digits] = bytes1(uint8(48 + uint64(value % 10)));
            value /= 10;
        }
        return string(buffer);
    }
}