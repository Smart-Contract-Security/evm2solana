library MessageHashUtils {
    function toEthSignedMessageHash(bytes32 messageHash) internal pure returns (bytes32 digest) {
        bytes memory prefix = "\x19Ethereum Signed Message:\n32";
        bytes memory combined = new bytes(60);
        for (uint64 i = 0; i < 28; i++) {
            combined[i] = prefix[i];
        }
        for (uint64 i = 0; i < 32; i++) {
            combined[28 + i] = messageHash[i];
        }
        digest = keccak256(combined);
    }

    function toEthSignedMessageHash(bytes memory message) internal pure returns (bytes32) {
        bytes memory prefix = "\x19Ethereum Signed Message:\n";
        bytes memory lenStr = bytes(uintToString(message.length));
        uint64 totalLen = uint64(prefix.length) + uint64(lenStr.length) + uint64(message.length);
        bytes memory combined = new bytes(totalLen);
        uint64 offset = 0;
        for (uint64 i = 0; i < uint64(prefix.length); i++) {
            combined[offset++] = prefix[i];
        }
        for (uint64 i = 0; i < uint64(lenStr.length); i++) {
            combined[offset++] = lenStr[i];
        }
        for (uint64 i = 0; i < uint64(message.length); i++) {
            combined[offset++] = message[i];
        }
        return keccak256(combined);
    }

    function toDataWithIntendedValidatorHash(address validator, bytes memory data) internal pure returns (bytes32) {
        bytes memory prefix = hex"19_00";
        uint64 totalLen = uint64(prefix.length) + 32 + uint64(data.length);
        bytes memory combined = new bytes(totalLen);
        uint64 offset = 0;
        for (uint64 i = 0; i < uint64(prefix.length); i++) {
            combined[offset++] = prefix[i];
        }
        bytes32 vBytes = bytes32(validator);
        for (uint64 i = 0; i < 32; i++) {
            combined[offset++] = vBytes[i];
        }
        for (uint64 i = 0; i < uint64(data.length); i++) {
            combined[offset++] = data[i];
        }
        return keccak256(combined);
    }

    function toTypedDataHash(bytes32 domainSeparator, bytes32 structHash) internal pure returns (bytes32 digest) {
        bytes memory prefix = hex"19_01";
        bytes memory combined = new bytes(66);
        combined[0] = prefix[0];
        combined[1] = prefix[1];
        for (uint64 i = 0; i < 32; i++) {
            combined[2 + i] = domainSeparator[i];
        }
        for (uint64 i = 0; i < 32; i++) {
            combined[34 + i] = structHash[i];
        }
        digest = keccak256(combined);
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