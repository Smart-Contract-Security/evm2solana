// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

library MessageHashUtils {
    function toString(uint256 value) private pure returns (string memory) {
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

    function toEthSignedMessageHash(bytes32 messageHash) internal pure returns (bytes32 digest) {
        bytes memory prefix = "\x19Ethereum Signed Message:\n32";
        bytes memory data = new bytes(60);
        for (uint256 i = 0; i < 28; i++) {
            data[i] = prefix[i];
        }
        for (uint256 i = 0; i < 32; i++) {
            data[28 + i] = messageHash[i];
        }
        digest = keccak256(data);
    }

    function toEthSignedMessageHash(bytes memory message) internal pure returns (bytes32) {
        bytes memory lenStr = bytes(toString(message.length));
        bytes memory prefix = "\x19Ethereum Signed Message:\n";
        uint256 totalLen = prefix.length + lenStr.length + message.length;
        bytes memory data = new bytes(totalLen);
        uint256 offset = 0;
        for (uint256 i = 0; i < prefix.length; i++) {
            data[offset++] = prefix[i];
        }
        for (uint256 i = 0; i < lenStr.length; i++) {
            data[offset++] = lenStr[i];
        }
        for (uint256 i = 0; i < message.length; i++) {
            data[offset++] = message[i];
        }
        return keccak256(data);
    }

    function toDataWithIntendedValidatorHash(address validator, bytes memory data) internal pure returns (bytes32) {
        bytes memory prefix = hex"1900";
        bytes memory addrBytes = abi.encodePacked(validator);
        uint256 totalLen = prefix.length + addrBytes.length + data.length;
        bytes memory packed = new bytes(totalLen);
        uint256 offset = 0;
        for (uint256 i = 0; i < prefix.length; i++) {
            packed[offset++] = prefix[i];
        }
        for (uint256 i = 0; i < addrBytes.length; i++) {
            packed[offset++] = addrBytes[i];
        }
        for (uint256 i = 0; i < data.length; i++) {
            packed[offset++] = data[i];
        }
        return keccak256(packed);
    }

    function toDataWithIntendedValidatorHash(
        address validator,
        bytes32 messageHash
    ) internal pure returns (bytes32 digest) {
        bytes memory data = new bytes(54);
        data[0] = 0x19;
        data[1] = 0x00;
        bytes memory addrBytes = abi.encodePacked(validator);
        for (uint256 i = 0; i < 20; i++) {
            data[2 + i] = addrBytes[i];
        }
        for (uint256 i = 0; i < 32; i++) {
            data[22 + i] = messageHash[i];
        }
        digest = keccak256(data);
    }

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
}