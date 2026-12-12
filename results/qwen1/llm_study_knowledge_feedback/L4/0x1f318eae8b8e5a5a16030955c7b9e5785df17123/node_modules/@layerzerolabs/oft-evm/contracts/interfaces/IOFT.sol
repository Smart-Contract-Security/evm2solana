// SPDX-License-Identifier: MIT

struct MessagingReceipt {
    bytes32 guid;
    uint64 nonce;
    MessagingFee fee;
}

struct MessagingFee {
    uint64 nativeFee;
    uint64 lzTokenFee;
}

struct SendParam {
    uint32 dstEid;
    bytes32 to;
    uint64 amountLD;
    uint64 minAmountLD;
    bytes extraOptions;
    bytes composeMsg;
    bytes oftCmd;
}

struct OFTLimit {
    uint64 minAmountLD;
    uint64 maxAmountLD;
}

struct OFTReceipt {
    uint64 amountSentLD;
    uint64 amountReceivedLD;
}

struct OFTFeeDetail {
    int64 feeAmountLD;
    string description;
}

@program_id("11111111111111111111111111111111")
interface IOFT {
    event OFTSent(
        bytes32 guid,
        uint32 dstEid,
        address fromAddress,
        uint64 amountSentLD,
        uint64 amountReceivedLD
    );
    event OFTReceived(
        bytes32 guid,
        uint32 srcEid,
        address toAddress,
        uint64 amountReceivedLD
    );

    function oftVersion() external view returns (bytes4 interfaceId, uint64 version);

    function token() external view returns (address);

    function approvalRequired() external view returns (bool);

    function sharedDecimals() external view returns (uint8);

    function quoteOFT(
        SendParam calldata _sendParam
    ) external view returns (OFTLimit memory, OFTFeeDetail[] memory oftFeeDetails, OFTReceipt memory);

    function quoteSend(SendParam calldata _sendParam, bool _payInLzToken) external view returns (MessagingFee memory);

    @account(dataAccount, writable)
    function send(
        SendParam calldata _sendParam,
        MessagingFee calldata _fee,
        address _refundAddress
    ) external returns (MessagingReceipt memory, OFTReceipt memory);
}