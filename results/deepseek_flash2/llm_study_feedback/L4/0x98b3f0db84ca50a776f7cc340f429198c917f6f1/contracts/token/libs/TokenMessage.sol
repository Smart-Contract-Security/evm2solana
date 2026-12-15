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
        bytes memory result = new bytes(64 + _metadata.length);
        result[0] = bytes1(uint8(uint256(_recipient >> 248)));
        result[1] = bytes1(uint8(uint256(_recipient >> 240)));
        result[2] = bytes1(uint8(uint256(_recipient >> 232)));
        result[3] = bytes1(uint8(uint256(_recipient >> 224)));
        result[4] = bytes1(uint8(uint256(_recipient >> 216)));
        result[5] = bytes1(uint8(uint256(_recipient >> 208)));
        result[6] = bytes1(uint8(uint256(_recipient >> 200)));
        result[7] = bytes1(uint8(uint256(_recipient >> 192)));
        result[8] = bytes1(uint8(uint256(_recipient >> 184)));
        result[9] = bytes1(uint8(uint256(_recipient >> 176)));
        result[10] = bytes1(uint8(uint256(_recipient >> 168)));
        result[11] = bytes1(uint8(uint256(_recipient >> 160)));
        result[12] = bytes1(uint8(uint256(_recipient >> 152)));
        result[13] = bytes1(uint8(uint256(_recipient >> 144)));
        result[14] = bytes1(uint8(uint256(_recipient >> 136)));
        result[15] = bytes1(uint8(uint256(_recipient >> 128)));
        result[16] = bytes1(uint8(uint256(_recipient >> 120)));
        result[17] = bytes1(uint8(uint256(_recipient >> 112)));
        result[18] = bytes1(uint8(uint256(_recipient >> 104)));
        result[19] = bytes1(uint8(uint256(_recipient >> 96)));
        result[20] = bytes1(uint8(uint256(_recipient >> 88)));
        result[21] = bytes1(uint8(uint256(_recipient >> 80)));
        result[22] = bytes1(uint8(uint256(_recipient >> 72)));
        result[23] = bytes1(uint8(uint256(_recipient >> 64)));
        result[24] = bytes1(uint8(uint256(_recipient >> 56)));
        result[25] = bytes1(uint8(uint256(_recipient >> 48)));
        result[26] = bytes1(uint8(uint256(_recipient >> 40)));
        result[27] = bytes1(uint8(uint256(_recipient >> 32)));
        result[28] = bytes1(uint8(uint256(_recipient >> 24)));
        result[29] = bytes1(uint8(uint256(_recipient >> 16)));
        result[30] = bytes1(uint8(uint256(_recipient >> 8)));
        result[31] = bytes1(uint8(uint256(_recipient)));
        
        result[32] = bytes1(uint8(_amount >> 248));
        result[33] = bytes1(uint8(_amount >> 240));
        result[34] = bytes1(uint8(_amount >> 232));
        result[35] = bytes1(uint8(_amount >> 224));
        result[36] = bytes1(uint8(_amount >> 216));
        result[37] = bytes1(uint8(_amount >> 208));
        result[38] = bytes1(uint8(_amount >> 200));
        result[39] = bytes1(uint8(_amount >> 192));
        result[40] = bytes1(uint8(_amount >> 184));
        result[41] = bytes1(uint8(_amount >> 176));
        result[42] = bytes1(uint8(_amount >> 168));
        result[43] = bytes1(uint8(_amount >> 160));
        result[44] = bytes1(uint8(_amount >> 152));
        result[45] = bytes1(uint8(_amount >> 144));
        result[46] = bytes1(uint8(_amount >> 136));
        result[47] = bytes1(uint8(_amount >> 128));
        result[48] = bytes1(uint8(_amount >> 120));
        result[49] = bytes1(uint8(_amount >> 112));
        result[50] = bytes1(uint8(_amount >> 104));
        result[51] = bytes1(uint8(_amount >> 96));
        result[52] = bytes1(uint8(_amount >> 88));
        result[53] = bytes1(uint8(_amount >> 80));
        result[54] = bytes1(uint8(_amount >> 72));
        result[55] = bytes1(uint8(_amount >> 64));
        result[56] = bytes1(uint8(_amount >> 56));
        result[57] = bytes1(uint8(_amount >> 48));
        result[58] = bytes1(uint8(_amount >> 40));
        result[59] = bytes1(uint8(_amount >> 32));
        result[60] = bytes1(uint8(_amount >> 24));
        result[61] = bytes1(uint8(_amount >> 16));
        result[62] = bytes1(uint8(_amount >> 8));
        result[63] = bytes1(uint8(_amount));
        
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
        result[0] = bytes1(uint8(uint256(_recipient >> 248)));
        result[1] = bytes1(uint8(uint256(_recipient >> 240)));
        result[2] = bytes1(uint8(uint256(_recipient >> 232)));
        result[3] = bytes1(uint8(uint256(_recipient >> 224)));
        result[4] = bytes1(uint8(uint256(_recipient >> 216)));
        result[5] = bytes1(uint8(uint256(_recipient >> 208)));
        result[6] = bytes1(uint8(uint256(_recipient >> 200)));
        result[7] = bytes1(uint8(uint256(_recipient >> 192)));
        result[8] = bytes1(uint8(uint256(_recipient >> 184)));
        result[9] = bytes1(uint8(uint256(_recipient >> 176)));
        result[10] = bytes1(uint8(uint256(_recipient >> 168)));
        result[11] = bytes1(uint8(uint256(_recipient >> 160)));
        result[12] = bytes1(uint8(uint256(_recipient >> 152)));
        result[13] = bytes1(uint8(uint256(_recipient >> 144)));
        result[14] = bytes1(uint8(uint256(_recipient >> 136)));
        result[15] = bytes1(uint8(uint256(_recipient >> 128)));
        result[16] = bytes1(uint8(uint256(_recipient >> 120)));
        result[17] = bytes1(uint8(uint256(_recipient >> 112)));
        result[18] = bytes1(uint8(uint256(_recipient >> 104)));
        result[19] = bytes1(uint8(uint256(_recipient >> 96)));
        result[20] = bytes1(uint8(uint256(_recipient >> 88)));
        result[21] = bytes1(uint8(uint256(_recipient >> 80)));
        result[22] = bytes1(uint8(uint256(_recipient >> 72)));
        result[23] = bytes1(uint8(uint256(_recipient >> 64)));
        result[24] = bytes1(uint8(uint256(_recipient >> 56)));
        result[25] = bytes1(uint8(uint256(_recipient >> 48)));
        result[26] = bytes1(uint8(uint256(_recipient >> 40)));
        result[27] = bytes1(uint8(uint256(_recipient >> 32)));
        result[28] = bytes1(uint8(uint256(_recipient >> 24)));
        result[29] = bytes1(uint8(uint256(_recipient >> 16)));
        result[30] = bytes1(uint8(uint256(_recipient >> 8)));
        result[31] = bytes1(uint8(uint256(_recipient)));
        
        result[32] = bytes1(uint8(_amount >> 248));
        result[33] = bytes1(uint8(_amount >> 240));
        result[34] = bytes1(uint8(_amount >> 232));
        result[35] = bytes1(uint8(_amount >> 224));
        result[36] = bytes1(uint8(_amount >> 216));
        result[37] = bytes1(uint8(_amount >> 208));
        result[38] = bytes1(uint8(_amount >> 200));
        result[39] = bytes1(uint8(_amount >> 192));
        result[40] = bytes1(uint8(_amount >> 184));
        result[41] = bytes1(uint8(_amount >> 176));
        result[42] = bytes1(uint8(_amount >> 168));
        result[43] = bytes1(uint8(_amount >> 160));
        result[44] = bytes1(uint8(_amount >> 152));
        result[45] = bytes1(uint8(_amount >> 144));
        result[46] = bytes1(uint8(_amount >> 136));
        result[47] = bytes1(uint8(_amount >> 128));
        result[48] = bytes1(uint8(_amount >> 120));
        result[49] = bytes1(uint8(_amount >> 112));
        result[50] = bytes1(uint8(_amount >> 104));
        result[51] = bytes1(uint8(_amount >> 96));
        result[52] = bytes1(uint8(_amount >> 88));
        result[53] = bytes1(uint8(_amount >> 80));
        result[54] = bytes1(uint8(_amount >> 72));
        result[55] = bytes1(uint8(_amount >> 64));
        result[56] = bytes1(uint8(_amount >> 56));
        result[57] = bytes1(uint8(_amount >> 48));
        result[58] = bytes1(uint8(_amount >> 40));
        result[59] = bytes1(uint8(_amount >> 32));
        result[60] = bytes1(uint8(_amount >> 24));
        result[61] = bytes1(uint8(_amount >> 16));
        result[62] = bytes1(uint8(_amount >> 8));
        result[63] = bytes1(uint8(_amount));
        
        return result;
    }

    function recipient(bytes calldata message) internal pure returns (bytes32) {
        bytes32 result;
        for (uint256 i = 0; i < 32; i++) {
            result = (result << 8) | bytes32(uint256(uint8(message[i])));
        }
        return result;
    }

    function amount(bytes calldata message) internal pure returns (uint256) {
        uint256 result;
        for (uint256 i = 0; i < 32; i++) {
            result = (result << 8) | uint256(uint8(message[32 + i]));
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
        uint256 len = message.length - METADATA_OFFSET;
        bytes memory result = new bytes(len);
        for (uint256 i = 0; i < len; i++) {
            result[i] = message[METADATA_OFFSET + i];
        }
        return result;
    }
}