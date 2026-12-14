// SPDX-License-Identifier: MIT
// OpenZeppelin Contracts (last updated v5.1.0) (utils/cryptography/MessageHashUtils.sol)

library MessageHashUtils {
    function toEthSignedMessageHash(bytes32 messageHash) internal pure returns (bytes32 digest) {
        bytes memory prefix = "\x19Ethereum Signed Message:\n32";
        bytes memory input = new bytes(prefix.length + 32);
        for (uint i = 0; i < prefix.length; i++) {
            input[i] = prefix[i];
        }
        for (uint i = 0; i < 32; i++) {
            input[prefix.length + i] = messageHash[i];
        }
        digest = keccak256(input);
    }

    function toEthSignedMessageHash(bytes memory message) internal pure returns (bytes32) {
        bytes memory prefix = bytes.concat("\x19Ethereum Signed Message:\n", bytes(toString(message.length)));
        return keccak256(bytes.concat(prefix, message));
    }

    function toDataWithIntendedValidatorHash(address validator, bytes memory data) internal pure returns (bytes32) {
        bytes memory prefix = hex"1900";
        bytes memory input = new bytes(prefix.length + 32 + data.length);
        for (uint i = 0; i < prefix.length; i++) {
            input[i] = prefix[i];
        }
        for (uint i = 0; i < 32; i++) {
            input[prefix.length + i] = validator[i];
        }
        for (uint i = 0; i < data.length; i++) {
            input[prefix.length + 32 + i] = data[i];
        }
        return keccak256(input);
    }

    function toTypedDataHash(bytes32 domainSeparator, bytes32 structHash) internal pure returns (bytes32 digest) {
        bytes memory prefix = hex"1901";
        bytes memory input = new bytes(prefix.length + 64);
        for (uint i = 0; i < prefix.length; i++) {
            input[i] = prefix[i];
        }
        for (uint i = 0; i < 32; i++) {
            input[prefix.length + i] = domainSeparator[i];
        }
        for (uint i = 0; i < 32; i++) {
            input[prefix.length + 32 + i] = structHash[i];
        }
        digest = keccak256(input);
    }

    function toString(uint256 value) internal pure returns (string memory) {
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