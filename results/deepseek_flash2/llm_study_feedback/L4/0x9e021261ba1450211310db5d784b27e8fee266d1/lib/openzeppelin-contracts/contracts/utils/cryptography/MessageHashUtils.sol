// SPDX-License-Identifier: MIT
// OpenZeppelin Contracts (last updated v5.6.0) (utils/cryptography/MessageHashUtils.sol)

pragma solidity ^0.8.24;

/**
 * @dev Signature message hash utilities for producing digests to be consumed by {ECDSA} recovery or signing.
 *
 * The library provides methods for generating a hash of a message that conforms to the
 * https://eips.ethereum.org/EIPS/eip-191[ERC-191] and https://eips.ethereum.org/EIPS/eip-712[EIP 712]
 * specifications.
 */
library MessageHashUtils {
    /**
     * @dev Returns the keccak256 digest of an ERC-191 signed data with version
     * `0x45` (`personal_sign` messages).
     *
     * The digest is calculated by prefixing a bytes32 `messageHash` with
     * `"\x19Ethereum Signed Message:\n32"` and hashing the result. It corresponds with the
     * hash signed when using the https://ethereum.org/en/developers/docs/apis/json-rpc/#eth_sign[`eth_sign`] JSON-RPC method.
     *
     * NOTE: The `messageHash` parameter is intended to be the result of hashing a raw message with
     * keccak256, although any bytes32 value can be safely used because the final digest will
     * be re-hashed.
     *
     * See {ECDSA-recover}.
     */
    function toEthSignedMessageHash(bytes32 messageHash) internal pure returns (bytes32 digest) {
        bytes memory prefix = "\x19Ethereum Signed Message:\n32";
        digest = keccak256(abi.encodePacked(prefix, messageHash));
    }

    /**
     * @dev Returns the keccak256 digest of an ERC-191 signed data with version
     * `0x45` (`personal_sign` messages).
     *
     * The digest is calculated by prefixing an arbitrary `message` with
     * `"\x19Ethereum Signed Message:\n" + len(message)` and hashing the result. It corresponds with the
     * hash signed when using the https://ethereum.org/en/developers/docs/apis/json-rpc/#eth_sign[`eth_sign`] JSON-RPC method.
     *
     * See {ECDSA-recover}.
     */
    function toEthSignedMessageHash(bytes memory message) internal pure returns (bytes32) {
        bytes memory prefix = "\x19Ethereum Signed Message:\n";
        bytes memory lenStr = toString(message.length);
        bytes memory combined = new bytes(prefix.length + lenStr.length + message.length);
        uint256 offset = 0;
        for (uint256 i = 0; i < prefix.length; i++) {
            combined[offset + i] = prefix[i];
        }
        offset += prefix.length;
        for (uint256 i = 0; i < lenStr.length; i++) {
            combined[offset + i] = lenStr[i];
        }
        offset += lenStr.length;
        for (uint256 i = 0; i < message.length; i++) {
            combined[offset + i] = message[i];
        }
        return keccak256(combined);
    }

    /**
     * @dev Returns the keccak256 digest of an ERC-191 signed data with version
     * `0x00` (data with intended validator).
     *
     * The digest is calculated by prefixing an arbitrary `data` with `"\x19\x00"` and the intended
     * `validator` address. Then hashing the result.
     *
     * See {ECDSA-recover}.
     */
    function toDataWithIntendedValidatorHash(address validator, bytes memory data) internal pure returns (bytes32) {
        return keccak256(abi.encodePacked(hex"1900", validator, data));
    }

    /**
     * @dev Variant of {toDataWithIntendedValidatorHash-address-bytes} optimized for cases where `data` is a bytes32.
     */
    function toDataWithIntendedValidatorHash(
        address validator,
        bytes32 messageHash
    ) internal pure returns (bytes32 digest) {
        digest = keccak256(abi.encodePacked(hex"1900", validator, messageHash));
    }

    /**
     * @dev Returns the keccak256 digest of an EIP-712 typed data (ERC-191 version `0x01`).
     *
     * The digest is calculated from a `domainSeparator` and a `structHash`, by prefixing them with
     * `\x19\x01` and hashing the result. It corresponds to the hash signed by the
     * https://eips.ethereum.org/EIPS/eip-712[`eth_signTypedData`] JSON-RPC method as part of EIP-712.
     *
     * See {ECDSA-recover}.
     */
    function toTypedDataHash(bytes32 domainSeparator, bytes32 structHash) internal pure returns (bytes32 digest) {
        digest = keccak256(abi.encodePacked(hex"1901", domainSeparator, structHash));
    }

    /**
     * @dev Returns the EIP-712 domain separator constructed from an `eip712Domain`. See {IERC5267-eip712Domain}
     *
     * This function dynamically constructs the domain separator based on which fields are present in the
     * `fields` parameter. It contains flags that indicate which domain fields are present:
     *
     * * Bit 0 (0x01): name
     * * Bit 1 (0x02): version
     * * Bit 2 (0x04): chainId
     * * Bit 3 (0x08): verifyingContract
     * * Bit 4 (0x10): salt
     *
     * Arguments that correspond to fields which are not present in `fields` are ignored. For example, if `fields` is
     * `0x0f` (`0b01111`), then the `salt` parameter is ignored.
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

    /// @dev Variant of {toDomainSeparator-bytes1-string-string-uint256-address-bytes32} that uses hashed name and version.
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

    /// @dev Builds an EIP-712 domain type hash depending on the `fields` provided, following https://eips.ethereum.org/EIPS/eip-5267[ERC-5267]
    function toDomainTypeHash(bytes1 fields) internal pure returns (bytes32 hash) {
        require(fields & 0x20 != 0x20, "ERC5267ExtensionsNotSupported");

        bytes memory typeString = "EIP712Domain(";
        if (fields & 0x01 != 0) {
            typeString = abi.encodePacked(typeString, "string name,");
        }
        if (fields & 0x02 != 0) {
            typeString = abi.encodePacked(typeString, "string version,");
        }
        if (fields & 0x04 != 0) {
            typeString = abi.encodePacked(typeString, "uint256 chainId,");
        }
        if (fields & 0x08 != 0) {
            typeString = abi.encodePacked(typeString, "address verifyingContract,");
        }
        if (fields & 0x10 != 0) {
            typeString = abi.encodePacked(typeString, "bytes32 salt,");
        }
        // if any field is enabled, remove the trailing comma
        if (fields & 0x1f != 0) {
            typeString = removeLastByte(typeString);
        }
        // add the closing brace
        typeString = abi.encodePacked(typeString, ")");

        hash = keccak256(typeString);
    }

    function toString(uint256 value) private pure returns (bytes memory) {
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

    function removeLastByte(bytes memory data) private pure returns (bytes memory) {
        require(data.length > 0, "Empty bytes");
        bytes memory result = new bytes(data.length - 1);
        for (uint256 i = 0; i < result.length; i++) {
            result[i] = data[i];
        }
        return result;
    }
}