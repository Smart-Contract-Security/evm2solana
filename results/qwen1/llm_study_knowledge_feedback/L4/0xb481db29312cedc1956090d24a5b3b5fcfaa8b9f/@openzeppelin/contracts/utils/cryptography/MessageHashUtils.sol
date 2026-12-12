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
        bytes memory prefix = hex"19_00";
        bytes memory result = new bytes(prefix.length + 32 + data.length);
        uint64 offset = 0;
        for (uint64 i = 0; i < prefix.length; i++) {
            result[offset++] = prefix[i];
        }
        bytes memory validatorBytes = abi.encodePacked(validator);
        for (uint64 i = 0; i < 32; i++) {
            result[offset++] = validatorBytes[i];
        }
        for (uint64 i = 0; i < data.length; i++) {
            result[offset++] = data[i];
        }
        return keccak256(result);
    }

    function toDataWithIntendedValidatorHash(
        address validator,
        bytes32 messageHash
    ) internal pure returns (bytes32 digest) {
        bytes memory prefix = hex"19_00";
        bytes memory data = new bytes(2 + 32 + 32);
        data[0] = prefix[0];
        data[1] = prefix[1];
        bytes memory validatorBytes = abi.encodePacked(validator);
        for (uint64 i = 0; i < 32; i++) {
            data[2 + i] = validatorBytes[i];
        }
        for (uint64 i = 0; i < 32; i++) {
            data[34 + i] = messageHash[i];
        }
        digest = keccak256(data);
    }

    function toTypedDataHash(bytes32 domainSeparator, bytes32 structHash) internal pure returns (bytes32 digest) {
        bytes memory prefix = hex"19_01";
        bytes memory data = new bytes(2 + 32 + 32);
        data[0] = prefix[0];
        data[1] = prefix[1];
        for (uint64 i = 0; i < 32; i++) {
            data[2 + i] = domainSeparator[i];
        }
        for (uint64 i = 0; i < 32; i++) {
            data[34 + i] = structHash[i];
        }
        digest = keccak256(data);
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