// SPDX-License-Identifier: MIT OR Apache-2.0
pragma solidity >=0.8.0;

library StandardHookMetadata {
    struct Metadata {
        uint16 variant;
        uint256 msgValue;
        uint256 gasLimit;
        address refundAddress;
    }

    uint8 private constant VARIANT_OFFSET = 0;
    uint8 private constant MSG_VALUE_OFFSET = 2;
    uint8 private constant GAS_LIMIT_OFFSET = 34;
    uint8 private constant REFUND_ADDRESS_OFFSET = 66;
    uint8 private constant FEE_TOKEN_OFFSET = 86;

    uint16 public constant VARIANT = 1;

    function variant(bytes calldata _metadata) internal pure returns (uint16) {
        if (_metadata.length < VARIANT_OFFSET + 2) return 0;
        uint16 result;
        for (uint256 i = 0; i < 2; i++) {
            result = (result << 8) | uint16(uint8(_metadata[VARIANT_OFFSET + i]));
        }
        return result;
    }

    function msgValue(
        bytes calldata _metadata,
        uint256 _default
    ) internal pure returns (uint256) {
        if (_metadata.length < MSG_VALUE_OFFSET + 32) return _default;
        uint256 result;
        for (uint256 i = 0; i < 32; i++) {
            result = (result << 8) | uint256(uint8(_metadata[MSG_VALUE_OFFSET + i]));
        }
        return result;
    }

    function gasLimit(
        bytes calldata _metadata,
        uint256 _default
    ) internal pure returns (uint256) {
        if (_metadata.length < GAS_LIMIT_OFFSET + 32) return _default;
        uint256 result;
        for (uint256 i = 0; i < 32; i++) {
            result = (result << 8) | uint256(uint8(_metadata[GAS_LIMIT_OFFSET + i]));
        }
        return result;
    }

    function gasLimit(
        bytes memory _metadata
    ) internal pure returns (uint256 _gasLimit) {
        if (_metadata.length < GAS_LIMIT_OFFSET + 32) return 50_000;
        _gasLimit = 0;
        for (uint256 i = 0; i < 32; i++) {
            _gasLimit = (_gasLimit << 8) | uint256(uint8(_metadata[GAS_LIMIT_OFFSET + i]));
        }
    }

    function _bytesToAddress(bytes memory b) private pure returns (address) {
        uint160 addr = 0;
        for (uint256 i = 0; i < 20 && i < b.length; i++) {
            addr = (addr << 8) | uint160(uint8(b[i]));
        }
        return address(addr);
    }

    function refundAddress(
        bytes calldata _metadata,
        address _default
    ) internal pure returns (address) {
        if (_metadata.length < REFUND_ADDRESS_OFFSET + 20) return _default;
        bytes memory temp = new bytes(20);
        for (uint256 i = 0; i < 20; i++) {
            temp[i] = _metadata[REFUND_ADDRESS_OFFSET + i];
        }
        return _bytesToAddress(temp);
    }

    function feeToken(
        bytes calldata _metadata,
        address _default
    ) internal pure returns (address) {
        if (_metadata.length < FEE_TOKEN_OFFSET + 20) return _default;
        bytes memory temp = new bytes(20);
        for (uint256 i = 0; i < 20; i++) {
            temp[i] = _metadata[FEE_TOKEN_OFFSET + i];
        }
        return _bytesToAddress(temp);
    }

    function feeToken(
        bytes memory _metadata
    ) internal pure returns (address _feeToken) {
        if (_metadata.length < FEE_TOKEN_OFFSET + 20) return address(0);
        bytes memory temp = new bytes(20);
        for (uint256 i = 0; i < 20; i++) {
            temp[i] = _metadata[FEE_TOKEN_OFFSET + i];
        }
        _feeToken = _bytesToAddress(temp);
    }

    function format(
        uint256 _msgValue,
        uint256 _gasLimit,
        address _refundAddress
    ) internal pure returns (bytes memory) {
        return abi.encodePacked(VARIANT, _msgValue, _gasLimit, _refundAddress);
    }

    function formatMetadata(
        uint256 _msgValue,
        uint256 _gasLimit,
        address _refundAddress,
        bytes memory _customMetadata
    ) internal pure returns (bytes memory) {
        return
            abi.encodePacked(
                VARIANT,
                _msgValue,
                _gasLimit,
                _refundAddress,
                _customMetadata
            );
    }

    function overrideMsgValue(
        uint256 _msgValue,
        address _sender
    ) internal pure returns (bytes memory) {
        return formatMetadata(_msgValue, uint256(0), _sender, "");
    }

    function overrideGasLimit(
        uint256 _gasLimit,
        address _sender
    ) internal pure returns (bytes memory) {
        return formatMetadata(uint256(0), _gasLimit, _sender, "");
    }

    function overrideRefundAddress(
        address _refundAddress
    ) internal pure returns (bytes memory) {
        return formatMetadata(uint256(0), uint256(0), _refundAddress, "");
    }

    function formatWithFeeToken(
        uint256 _msgValue,
        uint256 _gasLimit,
        address _refundAddress,
        address _feeToken
    ) internal pure returns (bytes memory) {
        return
            abi.encodePacked(
                VARIANT,
                _msgValue,
                _gasLimit,
                _refundAddress,
                _feeToken
            );
    }

    function getRefundAddress(
        bytes memory _metadata,
        address _default
    ) internal pure returns (address) {
        if (_metadata.length < REFUND_ADDRESS_OFFSET + 20) return _default;
        bytes memory temp = new bytes(20);
        for (uint256 i = 0; i < 20; i++) {
            temp[i] = _metadata[REFUND_ADDRESS_OFFSET + i];
        }
        return _bytesToAddress(temp);
    }
}