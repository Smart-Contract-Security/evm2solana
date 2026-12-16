// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

library MessageHashUtils {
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
        uint8 f = uint8(fields);
        if ((f & 0x01) != 0 && (f & 0x02) != 0 && (f & 0x04) != 0 && (f & 0x08) != 0 && (f & 0x10) != 0) {
            hash = keccak256(abi.encode(domainTypeHash, nameHash, versionHash, chainId, verifyingContract, salt));
        } else if ((f & 0x01) != 0 && (f & 0x02) != 0 && (f & 0x04) != 0 && (f & 0x08) != 0) {
            hash = keccak256(abi.encode(domainTypeHash, nameHash, versionHash, chainId, verifyingContract));
        } else if ((f & 0x01) != 0 && (f & 0x02) != 0 && (f & 0x04) != 0 && (f & 0x10) != 0) {
            hash = keccak256(abi.encode(domainTypeHash, nameHash, versionHash, chainId, salt));
        } else if ((f & 0x01) != 0 && (f & 0x02) != 0 && (f & 0x08) != 0 && (f & 0x10) != 0) {
            hash = keccak256(abi.encode(domainTypeHash, nameHash, versionHash, verifyingContract, salt));
        } else if ((f & 0x01) != 0 && (f & 0x04) != 0 && (f & 0x08) != 0 && (f & 0x10) != 0) {
            hash = keccak256(abi.encode(domainTypeHash, nameHash, chainId, verifyingContract, salt));
        } else if ((f & 0x02) != 0 && (f & 0x04) != 0 && (f & 0x08) != 0 && (f & 0x10) != 0) {
            hash = keccak256(abi.encode(domainTypeHash, versionHash, chainId, verifyingContract, salt));
        } else if ((f & 0x01) != 0 && (f & 0x02) != 0 && (f & 0x04) != 0) {
            hash = keccak256(abi.encode(domainTypeHash, nameHash, versionHash, chainId));
        } else if ((f & 0x01) != 0 && (f & 0x02) != 0 && (f & 0x08) != 0) {
            hash = keccak256(abi.encode(domainTypeHash, nameHash, versionHash, verifyingContract));
        } else if ((f & 0x01) != 0 && (f & 0x02) != 0 && (f & 0x10) != 0) {
            hash = keccak256(abi.encode(domainTypeHash, nameHash, versionHash, salt));
        } else if ((f & 0x01) != 0 && (f & 0x04) != 0 && (f & 0x08) != 0) {
            hash = keccak256(abi.encode(domainTypeHash, nameHash, chainId, verifyingContract));
        } else if ((f & 0x01) != 0 && (f & 0x04) != 0 && (f & 0x10) != 0) {
            hash = keccak256(abi.encode(domainTypeHash, nameHash, chainId, salt));
        } else if ((f & 0x01) != 0 && (f & 0x08) != 0 && (f & 0x10) != 0) {
            hash = keccak256(abi.encode(domainTypeHash, nameHash, verifyingContract, salt));
        } else if ((f & 0x02) != 0 && (f & 0x04) != 0 && (f & 0x08) != 0) {
            hash = keccak256(abi.encode(domainTypeHash, versionHash, chainId, verifyingContract));
        } else if ((f & 0x02) != 0 && (f & 0x04) != 0 && (f & 0x10) != 0) {
            hash = keccak256(abi.encode(domainTypeHash, versionHash, chainId, salt));
        } else if ((f & 0x02) != 0 && (f & 0x08) != 0 && (f & 0x10) != 0) {
            hash = keccak256(abi.encode(domainTypeHash, versionHash, verifyingContract, salt));
        } else if ((f & 0x04) != 0 && (f & 0x08) != 0 && (f & 0x10) != 0) {
            hash = keccak256(abi.encode(domainTypeHash, chainId, verifyingContract, salt));
        } else if ((f & 0x01) != 0 && (f & 0x02) != 0) {
            hash = keccak256(abi.encode(domainTypeHash, nameHash, versionHash));
        } else if ((f & 0x01) != 0 && (f & 0x04) != 0) {
            hash = keccak256(abi.encode(domainTypeHash, nameHash, chainId));
        } else if ((f & 0x01) != 0 && (f & 0x08) != 0) {
            hash = keccak256(abi.encode(domainTypeHash, nameHash, verifyingContract));
        } else if ((f & 0x01) != 0 && (f & 0x10) != 0) {
            hash = keccak256(abi.encode(domainTypeHash, nameHash, salt));
        } else if ((f & 0x02) != 0 && (f & 0x04) != 0) {
            hash = keccak256(abi.encode(domainTypeHash, versionHash, chainId));
        } else if ((f & 0x02) != 0 && (f & 0x08) != 0) {
            hash = keccak256(abi.encode(domainTypeHash, versionHash, verifyingContract));
        } else if ((f & 0x02) != 0 && (f & 0x10) != 0) {
            hash = keccak256(abi.encode(domainTypeHash, versionHash, salt));
        } else if ((f & 0x04) != 0 && (f & 0x08) != 0) {
            hash = keccak256(abi.encode(domainTypeHash, chainId, verifyingContract));
        } else if ((f & 0x04) != 0 && (f & 0x10) != 0) {
            hash = keccak256(abi.encode(domainTypeHash, chainId, salt));
        } else if ((f & 0x08) != 0 && (f & 0x10) != 0) {
            hash = keccak256(abi.encode(domainTypeHash, verifyingContract, salt));
        } else if ((f & 0x01) != 0) {
            hash = keccak256(abi.encode(domainTypeHash, nameHash));
        } else if ((f & 0x02) != 0) {
            hash = keccak256(abi.encode(domainTypeHash, versionHash));
        } else if ((f & 0x04) != 0) {
            hash = keccak256(abi.encode(domainTypeHash, chainId));
        } else if ((f & 0x08) != 0) {
            hash = keccak256(abi.encode(domainTypeHash, verifyingContract));
        } else if ((f & 0x10) != 0) {
            hash = keccak256(abi.encode(domainTypeHash, salt));
        } else {
            hash = keccak256(abi.encode(domainTypeHash));
        }
    }

    function toDomainTypeHash(bytes1 fields) internal pure returns (bytes32 hash) {
        require(fields & 0x20 != 0x20, "ERC5267ExtensionsNotSupported");

        uint8 f = uint8(fields);
        bool hasName = (f & 0x01) != 0;
        bool hasVersion = (f & 0x02) != 0;
        bool hasChainId = (f & 0x04) != 0;
        bool hasVerifyingContract = (f & 0x08) != 0;
        bool hasSalt = (f & 0x10) != 0;

        string memory typeString = "EIP712Domain(";
        bool first = true;

        if (hasName) {
            typeString = string(abi.encodePacked(typeString, first ? "" : ",", "string name"));
            first = false;
        }
        if (hasVersion) {
            typeString = string(abi.encodePacked(typeString, first ? "" : ",", "string version"));
            first = false;
        }
        if (hasChainId) {
            typeString = string(abi.encodePacked(typeString, first ? "" : ",", "uint256 chainId"));
            first = false;
        }
        if (hasVerifyingContract) {
            typeString = string(abi.encodePacked(typeString, first ? "" : ",", "address verifyingContract"));
            first = false;
        }
        if (hasSalt) {
            typeString = string(abi.encodePacked(typeString, first ? "" : ",", "bytes32 salt"));
            first = false;
        }

        typeString = string(abi.encodePacked(typeString, ")"));
        hash = keccak256(bytes(typeString));
    }
}