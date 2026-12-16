// SPDX-License-Identifier: MIT OR Apache-2.0
pragma solidity >=0.8.0;

library TokenMessage {
    uint8 internal constant RECIPIENT_OFFSET = 0;
    uint8 internal constant AMOUNT_OFFSET = 32;
    uint8 internal constant METADATA_OFFSET = 64;

    function format(
        bytes32 _recipient,
        uint256 _amount,
        bytes memory _metadata
    ) internal pure returns (bytes memory) {
        return abi.encodePacked(_recipient, _amount, _metadata);
    }

    function format(
        bytes32 _recipient,
        uint256 _amount
    ) internal pure returns (bytes memory) {
        return abi.encodePacked(_recipient, _amount);
    }

    function recipient(bytes memory message) internal pure returns (bytes32) {
        bytes32 result;
        assembly {
            result := mload(add(message, add(32, RECIPIENT_OFFSET)))
        }
        return result;
    }

    function amount(bytes memory message) internal pure returns (uint256) {
        uint256 result;
        assembly {
            result := mload(add(message, add(32, AMOUNT_OFFSET)))
        }
        return result;
    }

    // alias for ERC721
    function tokenId(bytes memory message) internal pure returns (uint256) {
        return amount(message);
    }

    function metadata(
        bytes memory message
    ) internal pure returns (bytes memory) {
        uint256 len = message.length;
        if (len <= METADATA_OFFSET) {
            return new bytes(0);
        }
        uint256 metaLen = len - METADATA_OFFSET;
        bytes memory result = new bytes(metaLen);
        for (uint256 i = 0; i < metaLen; i++) {
            result[i] = message[METADATA_OFFSET + i];
        }
        return result;
    }
}