// SPDX-License-Identifier: MIT OR Apache-2.0

library TokenMessage {
    uint8 internal constant RECIPIENT_OFFSET = 0;
    uint8 internal constant AMOUNT_OFFSET = 32;
    uint8 internal constant METADATA_OFFSET = 64;

    function format(
        bytes32 _recipient,
        uint256 _amount,
        bytes memory _metadata
    ) internal pure returns (bytes memory) {
        bytes memory result = new bytes(64 + _metadata.length);
        bytes32 recipientBytes = _recipient;
        uint256 amountBytes = _amount;
        
        for (uint256 i = 0; i < 32; i++) {
            result[i] = bytes1(recipientBytes[i]);
        }
        
        for (uint256 i = 0; i < 32; i++) {
            result[32 + i] = bytes1(uint8(amountBytes >> (248 - i * 8)));
        }
        
        for (uint256 i = 0; i < _metadata.length; i++) {
            result[64 + i] = _metadata[i];
        }
        
        return result;
    }

    function format(
        bytes32 _recipient,
        uint256 _amount
    ) internal pure returns (bytes memory) {
        bytes memory result = new bytes(64);
        bytes32 recipientBytes = _recipient;
        uint256 amountBytes = _amount;
        
        for (uint256 i = 0; i < 32; i++) {
            result[i] = bytes1(recipientBytes[i]);
        }
        
        for (uint256 i = 0; i < 32; i++) {
            result[32 + i] = bytes1(uint8(amountBytes >> (248 - i * 8)));
        }
        
        return result;
    }

    function recipient(bytes calldata message) internal pure returns (bytes32) {
        bytes32 result;
        for (uint256 i = 0; i < 32; i++) {
            result |= bytes32(bytes1(message[uint256(RECIPIENT_OFFSET) + i])) >> (i * 8);
        }
        return result;
    }

    function amount(bytes calldata message) internal pure returns (uint256) {
        uint256 result;
        for (uint256 i = 0; i < 32; i++) {
            result |= uint256(uint8(message[uint256(AMOUNT_OFFSET) + i])) << (248 - i * 8);
        }
        return result;
    }

    // alias for ERC721
    function tokenId(bytes calldata message) internal pure returns (uint256) {
        return amount(message);
    }

    function metadata(
        bytes calldata message
    ) internal pure returns (bytes memory) {
        uint256 start = uint256(METADATA_OFFSET);
        uint256 length = message.length - start;
        bytes memory result = new bytes(length);
        for (uint256 i = 0; i < length; i++) {
            result[i] = message[start + i];
        }
        return result;
    }
}