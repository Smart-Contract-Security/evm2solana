// SPDX-License-Identifier: MIT OR Apache-2.0

/*@@@@@@@       @@@@@@@@@
 @@@@@@@@@       @@@@@@@@@
  @@@@@@@@@       @@@@@@@@@
   @@@@@@@@@       @@@@@@@@@
    @@@@@@@@@@@@@@@@@@@@@@@@@
     @@@@@  HYPERLANE  @@@@@@@
    @@@@@@@@@@@@@@@@@@@@@@@@@
   @@@@@@@@@       @@@@@@@@@
  @@@@@@@@@       @@@@@@@@@
 @@@@@@@@@       @@@@@@@@@
@@@@@@@@@       @@@@@@@@*/

/**
 * Format of metadata:
 *
 * [0:2]   variant (uint16) = 1
 * [2:34]  msg.value (uint256)
 * [34:66] Gas limit for message (uint256)
 * [66:86] Refund address (address)
 * [86:106] Fee token address (address) - OPTIONAL, read if length >= 106
 *
 * Fee Token Semantics:
 * - When feeToken is address(0) or unspecified (metadata length < 106), fees are
 *   paid in native ETH via msg.value.
 * - When feeToken is set to a non-zero address, fees are paid in that ERC-20 token.
 *   The caller must approve the hook to spend the fee token before calling dispatch.
 *
 * IMPORTANT: Mixing fee denominations within a single dispatch is NOT supported.
 * All hooks in the call chain (requiredHook + hook, including any child hooks in
 * aggregation) must use the same fee denomination. Hooks that only support native
 * fees will reject metadata with a non-zero feeToken via supportsMetadata.
 *
 * The Mailbox.quoteDispatch function sums quotes from requiredHook and hook,
 * assuming both return values in the same denomination. This works because:
 * - Native-only hooks return 0 when feeToken is set (via supportsMetadata rejection)
 * - The requiredHook (typically ProtocolFee) returns 0 when protocolFee is 0, allowing
 *   ERC-20 fee tokens to be used with the default hook even when requiredHook exists
 */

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

    /**
     * @notice Returns the variant of the metadata.
     * @param _metadata ABI encoded standard hook metadata.
     * @return variant of the metadata as uint16.
     */
    function variant(bytes calldata _metadata) internal pure returns (uint16) {
        if (_metadata.length < VARIANT_OFFSET + 2) return 0;
        bytes memory data = _metadata;
        uint16 result = 0;
        result |= uint16(uint8(data[VARIANT_OFFSET])) << 8;
        result |= uint16(uint8(data[VARIANT_OFFSET + 1]));
        return result;
    }

    /**
     * @notice Returns the specified value for the message.
     * @param _metadata ABI encoded standard hook metadata.
     * @param _default Default fallback value.
     * @return Value for the message as uint256.
     */
    function msgValue(
        bytes calldata _metadata,
        uint256 _default
    ) internal pure returns (uint256) {
        if (_metadata.length < MSG_VALUE_OFFSET + 32) return _default;
        bytes memory data = _metadata;
        bytes32 result;
        for (uint256 i = 0; i < 32; i++) {
            result |= bytes32(uint256(uint8(data[MSG_VALUE_OFFSET + i])) << (248 - i * 8));
        }
        return uint256(result);
    }

    /**
     * @notice Returns the specified gas limit for the message.
     * @param _metadata ABI encoded standard hook metadata.
     * @param _default Default fallback gas limit.
     * @return Gas limit for the message as uint256.
     */
    function gasLimit(
        bytes calldata _metadata,
        uint256 _default
    ) internal pure returns (uint256) {
        if (_metadata.length < GAS_LIMIT_OFFSET + 32) return _default;
        bytes memory data = _metadata;
        bytes32 result;
        for (uint256 i = 0; i < 32; i++) {
            result |= bytes32(uint256(uint8(data[GAS_LIMIT_OFFSET + i])) << (248 - i * 8));
        }
        return uint256(result);
    }

    function gasLimit(
        bytes memory _metadata
    ) internal pure returns (uint256 _gasLimit) {
        if (_metadata.length < GAS_LIMIT_OFFSET + 32) return 50_000;
        bytes32 gasLimitBytes;
        for (uint256 i = 0; i < 32; i++) {
            gasLimitBytes |= bytes32(uint256(uint8(_metadata[GAS_LIMIT_OFFSET + i])) << (248 - i * 8));
        }
        _gasLimit = uint256(gasLimitBytes);
    }

    /**
     * @notice Returns the specified refund address for the message.
     * @param _metadata ABI encoded standard hook metadata.
     * @param _default Default fallback refund address.
     * @return Refund address for the message as address.
     */
    function refundAddress(
        bytes calldata _metadata,
        address _default
    ) internal pure returns (address) {
        if (_metadata.length < REFUND_ADDRESS_OFFSET + 20) return _default;
        bytes memory data = _metadata;
        bytes20 result;
        for (uint256 i = 0; i < 20; i++) {
            result |= bytes20(uint160(uint8(data[REFUND_ADDRESS_OFFSET + i])) << (152 - i * 8));
        }
        return address(bytes32(result) >> 96);
    }

    /**
     * @notice Returns the fee token address for token-based gas payments.
     * @param _metadata ABI encoded standard hook metadata.
     * @param _default Default fallback fee token (typically address(0) for native).
     * @return Fee token address at [86:106], or _default if metadata too short.
     */
    function feeToken(
        bytes calldata _metadata,
        address _default
    ) internal pure returns (address) {
        if (_metadata.length < FEE_TOKEN_OFFSET + 20) return _default;
        bytes memory data = _metadata;
        bytes20 result;
        for (uint256 i = 0; i < 20; i++) {
            result |= bytes20(uint160(uint8(data[FEE_TOKEN_OFFSET + i])) << (152 - i * 8));
        }
        return address(bytes32(result) >> 96);
    }

    /**
     * @notice Returns the fee token address for token-based gas payments (memory version).
     * @param _metadata ABI encoded standard hook metadata.
     * @return _feeToken Fee token address at [86:106], or address(0) if metadata too short.
     */
    function feeToken(
        bytes memory _metadata
    ) internal pure returns (address _feeToken) {
        if (_metadata.length < FEE_TOKEN_OFFSET + 20) return address(0);
        bytes20 feeTokenBytes;
        for (uint256 i = 0; i < 20; i++) {
            feeTokenBytes |= bytes20(uint160(uint8(_metadata[FEE_TOKEN_OFFSET + i])) << (152 - i * 8));
        }
        _feeToken = address(bytes32(feeTokenBytes) >> 96);
    }

    /**
     * @notice Formats the specified gas limit and refund address into standard hook metadata.
     * @param _msgValue msg.value for the message.
     * @param _gasLimit Gas limit for the message.
     * @param _refundAddress Refund address for the message.
     * @return ABI encoded standard hook metadata.
     */
    function format(
        uint256 _msgValue,
        uint256 _gasLimit,
        address _refundAddress
    ) internal pure returns (bytes memory) {
        return abi.encodePacked(VARIANT, _msgValue, _gasLimit, _refundAddress);
    }

    /**
     * @notice Formats the specified gas limit and refund address into standard hook metadata.
     * @param _msgValue msg.value for the message.
     * @param _gasLimit Gas limit for the message.
     * @param _refundAddress Refund address for the message.
     * @param _customMetadata Additional metadata to include in the standard hook metadata.
     * @return ABI encoded standard hook metadata.
     */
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

    /**
     * @notice Formats the specified gas limit and refund address into standard hook metadata.
     * @param _msgValue msg.value for the message.
     * @return ABI encoded standard hook metadata.
     */
    function overrideMsgValue(
        uint256 _msgValue
    ) internal view returns (bytes memory) {
        return formatMetadata(_msgValue, uint256(0), address(0), "");
    }

    /**
     * @notice Formats the specified gas limit and refund address into standard hook metadata.
     * @param _gasLimit Gas limit for the message.
     * @return ABI encoded standard hook metadata.
     */
    function overrideGasLimit(
        uint256 _gasLimit
    ) internal view returns (bytes memory) {
        return formatMetadata(uint256(0), _gasLimit, address(0), "");
    }

    /**
     * @notice Formats the specified refund address into standard hook metadata.
     * @param _refundAddress Refund address for the message.
     * @return ABI encoded standard hook metadata.
     */
    function overrideRefundAddress(
        address _refundAddress
    ) internal pure returns (bytes memory) {
        return formatMetadata(uint256(0), uint256(0), _refundAddress, "");
    }

    /**
     * @notice Formats metadata with fee token for token-based gas payments.
     * @param _msgValue msg.value for the message.
     * @param _gasLimit Gas limit for the message.
     * @param _refundAddress Refund address for the message.
     * @param _feeToken Fee token address for gas payment.
     * @return ABI encoded hook metadata with fee token at [86:106].
     */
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
        bytes20 refundAddressBytes;
        for (uint256 i = 0; i < 20; i++) {
            refundAddressBytes |= bytes20(uint160(uint8(_metadata[REFUND_ADDRESS_OFFSET + i])) << (152 - i * 8));
        }
        return address(bytes32(refundAddressBytes) >> 96);
    }
}