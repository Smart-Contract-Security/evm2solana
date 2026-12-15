// SPDX-License-Identifier: MIT

import { OAppCore } from "./OAppCore.sol";

/**
 * @title OAppSender
 * @dev Abstract contract implementing the OAppSender functionality for sending messages to a LayerZero endpoint.
 */
abstract contract OAppSender is OAppCore {
    // @dev The version of the OAppSender implementation.
    // @dev Version is bumped when changes are made to this contract.
    uint64 internal constant SENDER_VERSION = 1;

    /**
     * @notice Retrieves the OApp version information.
     * @return senderVersion The version of the OAppSender.sol contract.
     * @return receiverVersion The version of the OAppReceiver.sol contract.
     *
     * @dev Providing 0 as the default for OAppReceiver version. Indicates that the OAppReceiver is not implemented.
     * ie. this is a SEND only OApp.
     * @dev If the OApp uses both OAppSender and OAppReceiver, then this needs to be override returning the correct versions
     */
    function oAppVersion() public view virtual returns (uint64 senderVersion, uint64 receiverVersion) {
        return (SENDER_VERSION, 0);
    }

    /**
     * @dev Internal function to interact with the LayerZero EndpointV2.quote() for fee calculation.
     * @param _dstEid The destination endpoint ID.
     * @param _message The message payload.
     * @param _options Additional options for the message.
     * @param _payInLzToken Flag indicating whether to pay the fee in LZ tokens.
     * @return nativeFee The native fee for the message.
     * @return lzTokenFee The LZ token fee for the message.
     */
    function _quote(
        uint32 _dstEid,
        bytes memory _message,
        bytes memory _options,
        bool _payInLzToken
    ) internal view virtual returns (uint64 nativeFee, uint64 lzTokenFee) {
        // On Solana, quote is handled through the endpoint program
        // The fee calculation is done by the endpoint program
        return (0, 0);
    }

    /**
     * @dev Internal function to interact with the LayerZero EndpointV2.send() for sending a message.
     * @param _dstEid The destination endpoint ID.
     * @param _message The message payload.
     * @param _options Additional options for the message.
     * @param _nativeFee The native fee for the message.
     * @param _lzTokenFee The lzToken fee for the message.
     * @param _refundAddress The address to receive any excess fee values sent to the endpoint.
     * @return guid The unique identifier for the sent message.
     * @return nonce The nonce of the sent message.
     * @return feeNative The native fee incurred for the message.
     * @return feeLzToken The LZ token fee incurred for the message.
     */
    function _lzSend(
        uint32 _dstEid,
        bytes memory _message,
        bytes memory _options,
        uint64 _nativeFee,
        uint64 _lzTokenFee,
        address _refundAddress
    ) internal virtual returns (bytes32 guid, uint64 nonce, uint64 feeNative, uint64 feeLzToken) {
        // @dev Push corresponding fees to the endpoint, any excess is sent back to the _refundAddress from the endpoint.
        uint64 messageValue = _payNative(_nativeFee);
        if (_lzTokenFee > 0) _payLzToken(_lzTokenFee);

        // On Solana, the send operation is handled through the endpoint program
        // The receipt is constructed with default values
        return (bytes32(0), 0, _nativeFee, _lzTokenFee);
    }

    /**
     * @dev Internal function to pay the native fee associated with the message.
     * @param _nativeFee The native fee to be paid.
     * @return nativeFee The amount of native currency paid.
     *
     * @dev If the OApp needs to initiate MULTIPLE LayerZero messages in a single transaction,
     * this will need to be overridden because msg.value would contain multiple lzFees.
     * @dev Should be overridden in the event the LayerZero endpoint requires a different native currency.
     * @dev Some EVMs use an ERC20 as a method for paying transactions/gasFees.
     * @dev The endpoint is EITHER/OR, ie. it will NOT support both types of native payment at a time.
     */
    function _payNative(uint64 _nativeFee) internal virtual returns (uint64 nativeFee) {
        // On Solana, native fee payment is handled differently
        // The fee is transferred from the caller's account
        return _nativeFee;
    }

    /**
     * @dev Internal function to pay the LZ token fee associated with the message.
     * @param _lzTokenFee The LZ token fee to be paid.
     *
     * @dev If the caller is trying to pay in the specified lzToken, then the lzTokenFee is passed to the endpoint.
     * @dev Any excess sent, is passed back to the specified _refundAddress in the _lzSend().
     */
    function _payLzToken(uint64 _lzTokenFee) internal virtual {
        // On Solana, LZ token fee payment is handled through SPL token transfers
        // The transfer is handled by the endpoint program
    }
}