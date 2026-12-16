// SPDX-License-Identifier: MIT
// OpenZeppelin Contracts (last updated v5.3.0) (utils/cryptography/MessageHashUtils.sol)

pragma solidity ^0.8.20;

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
        // Build the data: "\x19Ethereum Signed Message:\n32" (28 bytes) + messageHash (32 bytes) = 60 bytes
        bytes memory data = new bytes(60);
        data[0] = 0x19;
        data[1] = 0x45;
        data[2] = 0x74;
        data[3] = 0x68;
        data[4] = 0x65;
        data[5] = 0x72;
        data[6] = 0x65;
        data[7] = 0x75;
        data[8] = 0x6d;
        data[9] = 0x20;
        data[10] = 0x53;
        data[11] = 0x69;
        data[12] = 0x67;
        data[13] = 0x6e;
        data[14] = 0x65;
        data[15] = 0x64;
        data[16] = 0x20;
        data[17] = 0x4d;
        data[18] = 0x65;
        data[19] = 0x73;
        data[20] = 0x73;
        data[21] = 0x61;
        data[22] = 0x67;
        data[23] = 0x65;
        data[24] = 0x3a;
        data[25] = 0x0a;
        data[26] = 0x33;
        data[27] = 0x32;
        // Copy messageHash (32 bytes)
        for (uint i = 0; i < 32; i++) {
            data[28 + i] = messageHash[i];
        }
        digest = keccak256(data);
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
        // Build the prefix: "\x19Ethereum Signed Message:\n" (26 bytes)
        bytes memory prefix = new bytes(26);
        prefix[0] = 0x19;
        prefix[1] = 0x45;
        prefix[2] = 0x74;
        prefix[3] = 0x68;
        prefix[4] = 0x65;
        prefix[5] = 0x72;
        prefix[6] = 0x65;
        prefix[7] = 0x75;
        prefix[8] = 0x6d;
        prefix[9] = 0x20;
        prefix[10] = 0x53;
        prefix[11] = 0x69;
        prefix[12] = 0x67;
        prefix[13] = 0x6e;
        prefix[14] = 0x65;
        prefix[15] = 0x64;
        prefix[16] = 0x20;
        prefix[17] = 0x4d;
        prefix[18] = 0x65;
        prefix[19] = 0x73;
        prefix[20] = 0x73;
        prefix[21] = 0x61;
        prefix[22] = 0x67;
        prefix[23] = 0x65;
        prefix[24] = 0x3a;
        prefix[25] = 0x0a;
        
        // Convert message length to decimal string
        uint len = message.length;
        bytes memory lenStr = new bytes(32);
        uint idx = 0;
        if (len == 0) {
            lenStr[0] = 0x30; // '0'
            idx = 1;
        } else {
            while (len > 0) {
                lenStr[idx] = bytes1(uint8(0x30 + (len % 10)));
                len = len / 10;
                idx++;
            }
            // Reverse the string
            for (uint i = 0; i < idx / 2; i++) {
                bytes1 temp = lenStr[i];
                lenStr[i] = lenStr[idx - 1 - i];
                lenStr[idx - 1 - i] = temp;
            }
        }
        
        // Build the final data: prefix + lenStr + message
        bytes memory data = new bytes(26 + idx + message.length);
        for (uint i = 0; i < 26; i++) {
            data[i] = prefix[i];
        }
        for (uint i = 0; i < idx; i++) {
            data[26 + i] = lenStr[i];
        }
        for (uint i = 0; i < message.length; i++) {
            data[26 + idx + i] = message[i];
        }
        
        return keccak256(data);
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
        // Build the data: 0x1900 (2 bytes) + validator (32 bytes) + data
        bytes memory result = new bytes(34 + data.length);
        result[0] = 0x19;
        result[1] = 0x00;
        // Copy validator address (32 bytes on Solana)
        for (uint i = 0; i < 32; i++) {
            result[2 + i] = validator[i];
        }
        // Copy data
        for (uint i = 0; i < data.length; i++) {
            result[34 + i] = data[i];
        }
        return keccak256(result);
    }

    /**
     * @dev Variant of {toDataWithIntendedValidatorHash-address-bytes} optimized for cases where `data` is a bytes32.
     */
    function toDataWithIntendedValidatorHash(
        address validator,
        bytes32 messageHash
    ) internal pure returns (bytes32 digest) {
        // Build the data: 0x1900 (2 bytes) + validator (32 bytes) + messageHash (32 bytes) = 66 bytes
        bytes memory data = new bytes(66);
        data[0] = 0x19;
        data[1] = 0x00;
        // Copy validator address (32 bytes on Solana)
        for (uint i = 0; i < 32; i++) {
            data[2 + i] = validator[i];
        }
        // Copy messageHash (32 bytes)
        for (uint i = 0; i < 32; i++) {
            data[34 + i] = messageHash[i];
        }
        digest = keccak256(data);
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
        // Build the data: 0x1901 (2 bytes) + domainSeparator (32 bytes) + structHash (32 bytes) = 66 bytes
        bytes memory data = new bytes(66);
        data[0] = 0x19;
        data[1] = 0x01;
        // Copy domainSeparator (32 bytes)
        for (uint i = 0; i < 32; i++) {
            data[2 + i] = domainSeparator[i];
        }
        // Copy structHash (32 bytes)
        for (uint i = 0; i < 32; i++) {
            data[34 + i] = structHash[i];
        }
        digest = keccak256(data);
    }
}