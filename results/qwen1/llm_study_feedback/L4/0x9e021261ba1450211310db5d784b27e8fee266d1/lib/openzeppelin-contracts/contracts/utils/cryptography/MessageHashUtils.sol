// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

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
        digest = keccak256(abi.encodePacked(prefix, messageHash));
    }

    function toEthSignedMessageHash(bytes memory message) internal pure returns (bytes32) {
        return
            keccak256(abi.encodePacked("\x19Ethereum Signed Message:\n", toString(message.length), message));
    }

    function toDataWithIntendedValidatorHash(address validator, bytes memory data) internal pure returns (bytes32) {
        return keccak256(abi.encodePacked(hex"19_00", validator, data));
    }

    function toDataWithIntendedValidatorHash(
        address validator,
        bytes32 messageHash
    ) internal pure returns (bytes32 digest) {
        digest = keccak256(abi.encodePacked(hex"19_00", validator, messageHash));
    }

    function toTypedDataHash(bytes32 domainSeparator, bytes32 structHash) internal pure returns (bytes32 digest) {
        digest = keccak256(abi.encodePacked(hex"19_01", domainSeparator, structHash));
    }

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

    function toDomainSeparator(
        bytes1 fields,
        bytes32 nameHash,
        bytes32 versionHash,
        uint256 chainId,
        address verifyingContract,
        bytes32 salt
    ) internal pure returns (bytes32 hash) {
        bytes32 domainTypeHash = toDomainTypeHash(fields);

        bytes memory encoded = abi.encodePacked(domainTypeHash);
        if (fields & 0x01 != 0) {
            encoded = abi.encodePacked(encoded, nameHash);
        }
        if (fields & 0x02 != 0) {
            encoded = abi.encodePacked(encoded, versionHash);
        }
        if (fields & 0x04 != 0) {
            encoded = abi.encodePacked(encoded, chainId);
        }
        if (fields & 0x08 != 0) {
            encoded = abi.encodePacked(encoded, verifyingContract);
        }
        if (fields & 0x10 != 0) {
            encoded = abi.encodePacked(encoded, salt);
        }

        hash = keccak256(encoded);
    }

    function toDomainTypeHash(bytes1 fields) internal pure returns (bytes32 hash) {
        if (fields & 0x20 == 0x20) revert("ERC5267ExtensionsNotSupported");

        bytes memory typeString = "EIP712Domain(";
        bool hasAny = false;

        if (fields & 0x01 != 0) {
            typeString = abi.encodePacked(typeString, "string name,");
            hasAny = true;
        }
        if (fields & 0x02 != 0) {
            typeString = abi.encodePacked(typeString, "string version,");
            hasAny = true;
        }
        if (fields & 0x04 != 0) {
            typeString = abi.encodePacked(typeString, "uint256 chainId,");
            hasAny = true;
        }
        if (fields & 0x08 != 0) {
            typeString = abi.encodePacked(typeString, "address verifyingContract,");
            hasAny = true;
        }
        if (fields & 0x10 != 0) {
            typeString = abi.encodePacked(typeString, "bytes32 salt,");
            hasAny = true;
        }

        if (hasAny) {
            bytes memory result = new bytes(typeString.length - 1);
            for (uint256 i = 0; i < typeString.length - 1; i++) {
                result[i] = typeString[i];
            }
            typeString = result;
        }

        typeString = abi.encodePacked(typeString, ")");

        hash = keccak256(typeString);
    }
}