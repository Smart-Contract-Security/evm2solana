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
        digest = sha256(data);
    }

    function toEthSignedMessageHash(bytes memory message) internal pure returns (bytes32) {
        bytes memory prefix = "\x19Ethereum Signed Message:\n";
        string memory lenStr = uintToString(uint64(message.length));
        bytes memory lenBytes = bytes(lenStr);
        bytes memory data = new bytes(prefix.length + lenBytes.length + message.length);
        uint64 offset = 0;
        for (uint64 i = 0; i < prefix.length; i++) {
            data[offset++] = prefix[i];
        }
        for (uint64 i = 0; i < lenBytes.length; i++) {
            data[offset++] = lenBytes[i];
        }
        for (uint64 i = 0; i < message.length; i++) {
            data[offset++] = message[i];
        }
        return sha256(data);
    }

    function toDataWithIntendedValidatorHash(address validator, bytes memory data) internal pure returns (bytes32) {
        bytes memory packed = new bytes(2 + 32 + data.length);
        packed[0] = 0x19;
        packed[1] = 0x00;
        for (uint64 i = 0; i < 32; i++) {
            packed[2 + i] = validator[i];
        }
        for (uint64 i = 0; i < data.length; i++) {
            packed[34 + i] = data[i];
        }
        return sha256(packed);
    }

    function toDataWithIntendedValidatorHash(
        address validator,
        bytes32 messageHash
    ) internal pure returns (bytes32 digest) {
        bytes memory data = new bytes(66);
        data[0] = 0x19;
        data[1] = 0x00;
        for (uint64 i = 0; i < 32; i++) {
            data[2 + i] = validator[i];
        }
        for (uint64 i = 0; i < 32; i++) {
            data[34 + i] = messageHash[i];
        }
        digest = sha256(data);
    }

    function toTypedDataHash(bytes32 domainSeparator, bytes32 structHash) internal pure returns (bytes32 digest) {
        bytes memory data = new bytes(66);
        data[0] = 0x19;
        data[1] = 0x01;
        for (uint64 i = 0; i < 32; i++) {
            data[2 + i] = domainSeparator[i];
        }
        for (uint64 i = 0; i < 32; i++) {
            data[34 + i] = structHash[i];
        }
        digest = sha256(data);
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
                sha256(bytes(name)),
                sha256(bytes(version)),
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
        uint8 f = uint8(fields);

        uint64 totalLen = 32;
        if (f & 0x01 != 0) totalLen += 32;
        if (f & 0x02 != 0) totalLen += 32;
        if (f & 0x04 != 0) totalLen += 32;
        if (f & 0x08 != 0) totalLen += 32;
        if (f & 0x10 != 0) totalLen += 32;

        bytes memory data = new bytes(totalLen);
        uint64 offset = 0;
        for (uint64 i = 0; i < 32; i++) {
            data[offset++] = domainTypeHash[i];
        }
        if (f & 0x01 != 0) {
            for (uint64 i = 0; i < 32; i++) {
                data[offset++] = nameHash[i];
            }
        }
        if (f & 0x02 != 0) {
            for (uint64 i = 0; i < 32; i++) {
                data[offset++] = versionHash[i];
            }
        }
        if (f & 0x04 != 0) {
            bytes32 chainIdBytes = bytes32(uint256(chainId));
            for (uint64 i = 0; i < 32; i++) {
                data[offset++] = chainIdBytes[i];
            }
        }
        if (f & 0x08 != 0) {
            for (uint64 i = 0; i < 32; i++) {
                data[offset++] = verifyingContract[i];
            }
        }
        if (f & 0x10 != 0) {
            for (uint64 i = 0; i < 32; i++) {
                data[offset++] = salt[i];
            }
        }

        hash = sha256(data);
    }

    function toDomainTypeHash(bytes1 fields) internal pure returns (bytes32 hash) {
        require(uint8(fields) & 0x20 == 0);

        uint8 f = uint8(fields);
        string memory typeStr = "EIP712Domain(";
        if (f & 0x01 != 0) typeStr = string.concat(typeStr, "string name,");
        if (f & 0x02 != 0) typeStr = string.concat(typeStr, "string version,");
        if (f & 0x04 != 0) typeStr = string.concat(typeStr, "uint64 chainId,");
        if (f & 0x08 != 0) typeStr = string.concat(typeStr, "address verifyingContract,");
        if (f & 0x10 != 0) typeStr = string.concat(typeStr, "bytes32 salt,");

        bytes memory typeBytes = bytes(typeStr);
        if (typeBytes.length > 13 && f & 0x1f != 0) {
            typeBytes[typeBytes.length - 1] = 0x29;
        } else {
            typeStr = string.concat(typeStr, ")");
        }

        hash = sha256(bytes(typeStr));
    }

    function uintToString(uint64 value) internal pure returns (string memory) {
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