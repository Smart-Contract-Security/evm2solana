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
        bytes memory lenStr = bytes(uintToString(message.length));
        bytes memory prefix = "\x19Ethereum Signed Message:\n";
        uint64 totalLen = uint64(prefix.length) + uint64(lenStr.length) + uint64(message.length);
        bytes memory data = new bytes(totalLen);
        uint64 offset = 0;
        for (uint64 i = 0; i < uint64(prefix.length); i++) {
            data[offset++] = prefix[i];
        }
        for (uint64 i = 0; i < uint64(lenStr.length); i++) {
            data[offset++] = lenStr[i];
        }
        for (uint64 i = 0; i < uint64(message.length); i++) {
            data[offset++] = message[i];
        }
        return keccak256(data);
    }

    function toDataWithIntendedValidatorHash(address validator, bytes memory data) internal pure returns (bytes32) {
        uint64 totalLen = 2 + 32 + uint64(data.length);
        bytes memory packed = new bytes(totalLen);
        packed[0] = hex"19";
        packed[1] = hex"00";
        bytes memory validatorBytes = abi.encodePacked(validator);
        for (uint64 i = 0; i < 32; i++) {
            packed[2 + i] = validatorBytes[i];
        }
        for (uint64 i = 0; i < uint64(data.length); i++) {
            packed[34 + i] = data[i];
        }
        return keccak256(packed);
    }

    function toDataWithIntendedValidatorHash(
        address validator,
        bytes32 messageHash
    ) internal pure returns (bytes32 digest) {
        bytes memory data = new bytes(66);
        data[0] = hex"19";
        data[1] = hex"00";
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