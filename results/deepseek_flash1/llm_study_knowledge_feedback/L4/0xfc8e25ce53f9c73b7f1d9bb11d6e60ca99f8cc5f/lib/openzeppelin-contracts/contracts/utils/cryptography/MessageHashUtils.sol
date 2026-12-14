// SPDX-License-Identifier: MIT
// OpenZeppelin Contracts (last updated v5.1.0) (utils/cryptography/MessageHashUtils.sol)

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
        // Solana doesn't support assembly, so we use a different approach
        // The prefix is "\x19Ethereum Signed Message:\n32" (28 bytes)
        // We need to concatenate the prefix with the messageHash and hash it
        bytes memory prefix = "\x19Ethereum Signed Message:\n32";
        bytes memory data = new bytes(prefix.length + 32);
        for (uint i = 0; i < prefix.length; i++) {
            data[i] = prefix[i];
        }
        for (uint i = 0; i < 32; i++) {
            data[prefix.length + i] = messageHash[i];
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
        // Convert message length to decimal string manually
        uint len = message.length;
        bytes memory lenStr;
        if (len == 0) {
            lenStr = "0";
        } else {
            // Count digits
            uint temp = len;
            uint digits = 0;
            while (temp > 0) {
                digits++;
                temp /= 10;
            }
            lenStr = new bytes(digits);
            temp = len;
            for (uint i = digits; i > 0; i--) {
                lenStr[i - 1] = bytes1(uint8(48 + (temp % 10)));
                temp /= 10;
            }
        }
        
        bytes memory prefix = "\x19Ethereum Signed Message:\n";
        bytes memory data = new bytes(prefix.length + lenStr.length + message.length);
        uint pos = 0;
        for (uint i = 0; i < prefix.length; i++) {
            data[pos++] = prefix[i];
        }
        for (uint i = 0; i < lenStr.length; i++) {
            data[pos++] = lenStr[i];
        }
        for (uint i = 0; i < message.length; i++) {
            data[pos++] = message[i];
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
        bytes memory prefix = new bytes(2);
        prefix[0] = 0x19;
        prefix[1] = 0x00;
        
        bytes memory result = new bytes(2 + 32 + data.length);
        result[0] = 0x19;
        result[1] = 0x00;
        for (uint i = 0; i < 32; i++) {
            result[2 + i] = validator[i];
        }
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
        // Solana doesn't support assembly, so we use a different approach
        // The prefix is "\x19\x00" (2 bytes)
        // Then the validator address (32 bytes on Solana)
        // Then the messageHash (32 bytes)
        bytes memory data = new bytes(2 + 32 + 32);
        data[0] = 0x19;
        data[1] = 0x00;
        for (uint i = 0; i < 32; i++) {
            data[2 + i] = validator[i];
        }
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
        // Solana doesn't support assembly, so we use a different approach
        // The prefix is "\x19\x01" (2 bytes)
        // Then the domainSeparator (32 bytes)
        // Then the structHash (32 bytes)
        bytes memory data = new bytes(2 + 32 + 32);
        data[0] = 0x19;
        data[1] = 0x01;
        for (uint i = 0; i < 32; i++) {
            data[2 + i] = domainSeparator[i];
        }
        for (uint i = 0; i < 32; i++) {
            data[34 + i] = structHash[i];
        }
        digest = keccak256(data);
    }
}