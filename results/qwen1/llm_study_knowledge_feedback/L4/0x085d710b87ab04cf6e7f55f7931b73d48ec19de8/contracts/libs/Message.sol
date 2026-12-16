// SPDX-License-Identifier: MIT OR Apache-2.0

import {TypeCasts} from "./TypeCasts.sol";

library Message {
    using TypeCasts for bytes32;

    uint64 private constant VERSION_OFFSET = 0;
    uint64 private constant NONCE_OFFSET = 1;
    uint64 private constant ORIGIN_OFFSET = 5;
    uint64 private constant SENDER_OFFSET = 9;
    uint64 private constant DESTINATION_OFFSET = 41;
    uint64 private constant RECIPIENT_OFFSET = 45;
    uint64 private constant BODY_OFFSET = 77;

    function formatMessage(
        uint8 _version,
        uint32 _nonce,
        uint32 _originDomain,
        bytes32 _sender,
        uint32 _destinationDomain,
        bytes32 _recipient,
        bytes memory _messageBody
    ) internal pure returns (bytes memory) {
        return
            abi.encodePacked(
                _version,
                _nonce,
                _originDomain,
                _sender,
                _destinationDomain,
                _recipient,
                _messageBody
            );
    }

    function id(bytes memory _message) internal pure returns (bytes32) {
        return keccak256(_message);
    }

    function version(bytes memory _message) internal pure returns (uint8) {
        uint8 result;
        assembly {
            result := mload(add(_message, 1))
        }
        return result;
    }

    function nonce(bytes memory _message) internal pure returns (uint32) {
        uint32 result;
        assembly {
            result := and(mload(add(_message, 5)), 0xFFFFFFFF)
        }
        return result;
    }

    function origin(bytes memory _message) internal pure returns (uint32) {
        uint32 result;
        assembly {
            result := and(mload(add(_message, 9)), 0xFFFFFFFF)
        }
        return result;
    }

    function sender(bytes memory _message) internal pure returns (bytes32) {
        bytes32 result;
        assembly {
            result := mload(add(_message, 41))
        }
        return result;
    }

    function senderAddress(
        bytes memory _message
    ) internal pure returns (address) {
        return sender(_message).bytes32ToAddress();
    }

    function destination(
        bytes memory _message
    ) internal pure returns (uint32) {
        uint32 result;
        assembly {
            result := and(mload(add(_message, 45)), 0xFFFFFFFF)
        }
        return result;
    }

    function recipient(
        bytes memory _message
    ) internal pure returns (bytes32) {
        bytes32 result;
        assembly {
            result := mload(add(_message, 77))
        }
        return result;
    }

    function recipientAddress(
        bytes memory _message
    ) internal pure returns (address) {
        return recipient(_message).bytes32ToAddress();
    }

    function body(
        bytes memory _message
    ) internal pure returns (bytes memory) {
        uint64 len;
        assembly {
            len := sub(mload(_message), 77)
        }
        bytes memory result = new bytes(len);
        for (uint64 i = 0; i < len; i++) {
            result[i] = _message[BODY_OFFSET + i];
        }
        return result;
    }
}