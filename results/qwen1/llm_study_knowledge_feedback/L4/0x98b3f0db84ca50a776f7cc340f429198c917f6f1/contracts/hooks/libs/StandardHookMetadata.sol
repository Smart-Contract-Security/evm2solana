// SPDX-License-Identifier: MIT OR Apache-2.0

library StandardHookMetadata {
    struct Metadata {
        uint16 variant;
        uint64 msgValue;
        uint64 gasLimit;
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
        return uint16(bytes2(_metadata[VARIANT_OFFSET:VARIANT_OFFSET + 2]));
    }

    function msgValue(
        bytes calldata _metadata,
        uint64 _default
    ) internal pure returns (uint64) {
        if (_metadata.length < MSG_VALUE_OFFSET + 32) return _default;
        return
            uint64(uint256(bytes32(_metadata[MSG_VALUE_OFFSET:MSG_VALUE_OFFSET + 32])));
    }

    function gasLimit(
        bytes calldata _metadata,
        uint64 _default
    ) internal pure returns (uint64) {
        if (_metadata.length < GAS_LIMIT_OFFSET + 32) return _default;
        return
            uint64(uint256(bytes32(_metadata[GAS_LIMIT_OFFSET:GAS_LIMIT_OFFSET + 32])));
    }

    function gasLimit(
        bytes memory _metadata
    ) internal pure returns (uint64 _gasLimit) {
        if (_metadata.length < GAS_LIMIT_OFFSET + 32) return 50_000;
        bytes32 chunk;
        for (uint8 i = 0; i < 32; i++) {
            chunk[i] = _metadata[GAS_LIMIT_OFFSET + i];
        }
        _gasLimit = uint64(uint256(chunk));
    }

    function refundAddress(
        bytes calldata _metadata,
        address _default
    ) internal pure returns (address) {
        if (_metadata.length < REFUND_ADDRESS_OFFSET + 32) return _default;
        address result;
        for (uint8 i = 0; i < 32; i++) {
            result[i] = _metadata[REFUND_ADDRESS_OFFSET + i];
        }
        return result;
    }

    function feeToken(
        bytes calldata _metadata,
        address _default
    ) internal pure returns (address) {
        if (_metadata.length < FEE_TOKEN_OFFSET + 32) return _default;
        address result;
        for (uint8 i = 0; i < 32; i++) {
            result[i] = _metadata[FEE_TOKEN_OFFSET + i];
        }
        return result;
    }

    function feeToken(
        bytes memory _metadata
    ) internal pure returns (address _feeToken) {
        if (_metadata.length < FEE_TOKEN_OFFSET + 32) return address(0);
        for (uint8 i = 0; i < 32; i++) {
            _feeToken[i] = _metadata[FEE_TOKEN_OFFSET + i];
        }
    }

    function format(
        uint64 _msgValue,
        uint64 _gasLimit,
        address _refundAddress
    ) internal pure returns (bytes memory) {
        return abi.encodePacked(VARIANT, _msgValue, _gasLimit, _refundAddress);
    }

    function formatMetadata(
        uint64 _msgValue,
        uint64 _gasLimit,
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
        uint64 _msgValue,
        address _sender
    ) internal pure returns (bytes memory) {
        return formatMetadata(_msgValue, uint64(0), _sender, "");
    }

    function overrideGasLimit(
        uint64 _gasLimit,
        address _sender
    ) internal pure returns (bytes memory) {
        return formatMetadata(uint64(0), _gasLimit, _sender, "");
    }

    function overrideRefundAddress(
        address _refundAddress
    ) internal pure returns (bytes memory) {
        return formatMetadata(uint64(0), uint64(0), _refundAddress, "");
    }

    function formatWithFeeToken(
        uint64 _msgValue,
        uint64 _gasLimit,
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
        if (_metadata.length < REFUND_ADDRESS_OFFSET + 32) return _default;
        address result;
        for (uint8 i = 0; i < 32; i++) {
            result[i] = _metadata[REFUND_ADDRESS_OFFSET + i];
        }
        return result;
    }
}