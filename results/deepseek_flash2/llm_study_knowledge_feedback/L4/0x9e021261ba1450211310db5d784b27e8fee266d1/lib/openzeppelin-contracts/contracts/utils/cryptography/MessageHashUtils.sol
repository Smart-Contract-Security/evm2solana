library MessageHashUtils {
    /**
     * @dev Returns the keccak256 digest of an ERC-191 signed data with version
     * `0x45` (`personal_sign` messages).
     */
    function toEthSignedMessageHash(bytes32 messageHash) internal pure returns (bytes32 digest) {
        bytes memory prefix = hex"19457468657265756d205369676e6564204d6573736167653a0a3332";
        digest = keccak256(bytes.concat(prefix, messageHash));
    }

    /**
     * @dev Returns the keccak256 digest of an ERC-191 signed data with version
     * `0x45` (`personal_sign` messages) for arbitrary messages.
     */
    function toEthSignedMessageHash(bytes memory message) internal pure returns (bytes32) {
        bytes memory prefix = hex"19457468657265756d205369676e6564204d6573736167653a0a";
        bytes memory lenStr = toString(message.length);
        bytes memory data = new bytes(prefix.length + lenStr.length + message.length);
        uint256 ptr = 0;
        for (uint256 i = 0; i < prefix.length; i++) {
            data[ptr + i] = prefix[i];
        }
        ptr += prefix.length;
        for (uint256 i = 0; i < lenStr.length; i++) {
            data[ptr + i] = lenStr[i];
        }
        ptr += lenStr.length;
        for (uint256 i = 0; i < message.length; i++) {
            data[ptr + i] = message[i];
        }
        return keccak256(data);
    }

    /**
     * @dev Returns the keccak256 digest of an ERC-191 signed data with version
     * `0x00` (data with intended validator).
     */
    function toDataWithIntendedValidatorHash(address validator, bytes memory data) internal pure returns (bytes32) {
        bytes memory prefix = hex"1900";
        bytes memory result = new bytes(prefix.length + 32 + data.length);
        uint256 ptr = 0;
        for (uint256 i = 0; i < prefix.length; i++) {
            result[ptr + i] = prefix[i];
        }
        ptr += prefix.length;
        for (uint256 i = 0; i < 32; i++) {
            result[ptr + i] = validator[i];
        }
        ptr += 32;
        for (uint256 i = 0; i < data.length; i++) {
            result[ptr + i] = data[i];
        }
        return keccak256(result);
    }

    /**
     * @dev Variant of {toDataWithIntendedValidatorHash-address-bytes} optimized for bytes32 data.
     */
    function toDataWithIntendedValidatorHash(
        address validator,
        bytes32 messageHash
    ) internal pure returns (bytes32 digest) {
        bytes memory data = new bytes(54);
        data[0] = 0x19;
        data[1] = 0x00;
        for (uint256 i = 0; i < 32; i++) {
            data[2 + i] = validator[i];
        }
        for (uint256 i = 0; i < 32; i++) {
            data[34 + i] = messageHash[i];
        }
        digest = keccak256(data);
    }

    /**
     * @dev Returns the keccak256 digest of an EIP-712 typed data (ERC-191 version `0x01`).
     */
    function toTypedDataHash(bytes32 domainSeparator, bytes32 structHash) internal pure returns (bytes32 digest) {
        bytes memory data = new bytes(66);
        data[0] = 0x19;
        data[1] = 0x01;
        for (uint256 i = 0; i < 32; i++) {
            data[2 + i] = domainSeparator[i];
        }
        for (uint256 i = 0; i < 32; i++) {
            data[34 + i] = structHash[i];
        }
        digest = keccak256(data);
    }

    /**
     * @dev Returns the EIP-712 domain separator constructed from an `eip712Domain`.
     */
    function toDomainSeparator(
        bytes1 fields,
        string memory name,
        string memory version,
        uint256 chainId,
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

    /// @dev Variant of {toDomainSeparator} that uses hashed name and version.
    function toDomainSeparator(
        bytes1 fields,
        bytes32 nameHash,
        bytes32 versionHash,
        uint256 chainId,
        address verifyingContract,
        bytes32 salt
    ) internal pure returns (bytes32 hash) {
        bytes32 domainTypeHash = toDomainTypeHash(fields);

        bytes memory data = new bytes(160);
        uint256 ptr = 0;

        // Write domainTypeHash
        for (uint256 i = 0; i < 32; i++) {
            data[ptr + i] = domainTypeHash[i];
        }
        ptr += 32;

        // Write fields based on flags
        if (uint8(fields) & 0x01 != 0) {
            for (uint256 i = 0; i < 32; i++) {
                data[ptr + i] = nameHash[i];
            }
            ptr += 32;
        }
        if (uint8(fields) & 0x02 != 0) {
            for (uint256 i = 0; i < 32; i++) {
                data[ptr + i] = versionHash[i];
            }
            ptr += 32;
        }
        if (uint8(fields) & 0x04 != 0) {
            for (uint256 i = 0; i < 32; i++) {
                data[ptr + i] = bytes32(chainId)[i];
            }
            ptr += 32;
        }
        if (uint8(fields) & 0x08 != 0) {
            for (uint256 i = 0; i < 32; i++) {
                data[ptr + i] = bytes32(uint256(uint160(verifyingContract)))[i];
            }
            ptr += 32;
        }
        if (uint8(fields) & 0x10 != 0) {
            for (uint256 i = 0; i < 32; i++) {
                data[ptr + i] = salt[i];
            }
            ptr += 32;
        }

        // Resize data to actual length
        bytes memory result = new bytes(ptr);
        for (uint256 i = 0; i < ptr; i++) {
            result[i] = data[i];
        }

        hash = keccak256(result);
    }

    /// @dev Builds an EIP-712 domain type hash depending on the `fields` provided.
    function toDomainTypeHash(bytes1 fields) internal pure returns (bytes32 hash) {
        if (uint8(fields) & 0x20 == 0x20) {
            // ERC5267ExtensionsNotSupported - return hash of empty string
            return keccak256("");
        }

        bytes memory typeString = "EIP712Domain(";
        uint256 ptr = 13; // length of "EIP712Domain("

        // name field
        if (uint8(fields) & 0x01 != 0) {
            typeString = bytes.concat(typeString, "string name,");
            ptr += 12;
        }
        // version field
        if (uint8(fields) & 0x02 != 0) {
            typeString = bytes.concat(typeString, "string version,");
            ptr += 15;
        }
        // chainId field
        if (uint8(fields) & 0x04 != 0) {
            typeString = bytes.concat(typeString, "uint256 chainId,");
            ptr += 16;
        }
        // verifyingContract field
        if (uint8(fields) & 0x08 != 0) {
            typeString = bytes.concat(typeString, "address verifyingContract,");
            ptr += 26;
        }
        // salt field
        if (uint8(fields) & 0x10 != 0) {
            typeString = bytes.concat(typeString, "bytes32 salt,");
            ptr += 13;
        }

        // Remove trailing comma if any field is enabled
        if (uint8(fields) & 0x1f != 0) {
            typeString = bytes.concat(typeString, ")");
        } else {
            typeString = bytes.concat(typeString, ")");
        }

        hash = keccak256(typeString);
    }

    /**
     * @dev Converts a uint256 to its ASCII string decimal representation.
     */
    function toString(uint256 value) internal pure returns (bytes memory) {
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