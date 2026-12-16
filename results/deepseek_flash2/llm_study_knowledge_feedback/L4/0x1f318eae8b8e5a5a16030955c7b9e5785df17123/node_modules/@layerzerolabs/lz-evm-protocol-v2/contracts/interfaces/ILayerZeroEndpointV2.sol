// SPDX-License-Identifier: MIT

struct MessagingParams {
    uint32 dstEid;
    bytes32 receiver;
    bytes message;
    bytes options;
    bool payInLzToken;
}

struct MessagingReceipt {
    bytes32 guid;
    uint64 nonce;
    MessagingFee fee;
}

struct MessagingFee {
    uint64 nativeFee;
    uint64 lzTokenFee;
}

struct Origin {
    uint32 srcEid;
    bytes32 sender;
    uint64 nonce;
}

interface ILayerZeroEndpointV2 {
    event PacketSent(bytes encodedPayload, bytes options, address sendLibrary);

    event PacketVerified(Origin origin, address receiver, bytes32 payloadHash);

    event PacketDelivered(Origin origin, address receiver);

    event LzReceiveAlert(
        address indexed receiver,
        address indexed executor,
        Origin origin,
        bytes32 guid,
        uint64 gas,
        uint64 value,
        bytes message,
        bytes extraData,
        bytes reason
    );

    event LzTokenSet(address token);

    event DelegateSet(address sender, address delegate);

    function quote(MessagingParams memory _params, address _sender) external view returns (MessagingFee memory);

    function send(
        MessagingParams memory _params,
        address _refundAddress
    ) external payable returns (MessagingReceipt memory);

    function verify(Origin memory _origin, address _receiver, bytes32 _payloadHash) external;

    function verifiable(Origin memory _origin, address _receiver) external view returns (bool);

    function initializable(Origin memory _origin, address _receiver) external view returns (bool);

    function lzReceive(
        Origin memory _origin,
        address _receiver,
        bytes32 _guid,
        bytes memory _message,
        bytes memory _extraData
    ) external payable;

    function clear(address _oapp, Origin memory _origin, bytes32 _guid, bytes memory _message) external;

    function setLzToken(address _lzToken) external;

    function lzToken() external view returns (address);

    function nativeToken() external view returns (address);

    function setDelegate(address _delegate) external;
}