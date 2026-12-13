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
        bytes memory prefix = "\x19Ethereum Signed Message:\n32";
        bytes memory input = new bytes(prefix.length + 32);
        for (uint256 i = 0; i < prefix.length; i++) {
            input[i] = prefix[i];
        }
        for (uint256 i = 0; i < 32; i++) {
            input[prefix.length + i] = messageHash[i];
        }
        digest = keccak256(input);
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
        bytes memory input = new bytes(prefix.length + lenStr.length + message.length);
        for (uint256 i = 0; i < prefix.length; i++) {
            input[i] = prefix[i];
        }
        for (uint256 i = 0; i < lenStr.length; i++) {
            input[prefix.length + i] = lenStr[i];
        }
        for (uint256 i = 0; i < message.length; i++) {
            input[prefix.length + lenStr.length + i] = message[i];
        }
        return keccak256(input);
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
        bytes memory input = new bytes(2 + 20 + data.length);
        input[0] = 0x19;
        input[1] = 0x00;
        for (uint256 i = 0; i < 20; i++) {
            input[2 + i] = validator[i];
        }
        for (uint256 i = 0; i < data.length; i++) {
            input[22 + i] = data[i];
        }
        return keccak256(input);
    }

    /**
     * @dev Variant of {toDataWithIntendedValidatorHash-address-bytes} optimized for cases where `data` is a bytes32.
     */
    function toDataWithIntendedValidatorHash(
        address validator,
        bytes32 messageHash
    ) internal pure returns (bytes32 digest) {
        bytes memory input = new bytes(2 + 20 + 32);
        input[0] = 0x19;
        input[1] = 0x00;
        for (uint256 i = 0; i < 20; i++) {
            input[2 + i] = validator[i];
        }
        for (uint256 i = 0; i < 32; i++) {
            input[22 + i] = messageHash[i];
        }
        digest = keccak256(input);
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
        bytes memory input = new bytes(2 + 32 + 32);
        input[0] = 0x19;
        input[1] = 0x01;
        for (uint256 i = 0; i < 32; i++) {
            input[2 + i] = domainSeparator[i];
        }
        for (uint256 i = 0; i < 32; i++) {
            input[34 + i] = structHash[i];
        }
        digest = keccak256(input);
    }

    /**
     * @dev Converts a uint256 to its ASCII string decimal representation.
     */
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
}