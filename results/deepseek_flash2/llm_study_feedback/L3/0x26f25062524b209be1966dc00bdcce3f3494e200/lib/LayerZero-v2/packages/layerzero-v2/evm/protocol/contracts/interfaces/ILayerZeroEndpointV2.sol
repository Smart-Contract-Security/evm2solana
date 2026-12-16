// SPDX-License-Identifier: MIT

pragma solidity >=0.8.0;

interface IMessageLibManager {
    event SetSendLibrary(address sender, uint32 dstEid, address lib);
    event SetReceiveLibrary(address receiver, uint32 srcEid, address lib);
    event SetReceiveLibraryTimeout(address receiver, uint32 srcEid, uint256 timeout, address lib);
    event SetDefaultSendLibrary(uint32 dstEid, address lib);
    event SetDefaultReceiveLibrary(uint32 srcEid, address lib);
    event SetDefaultReceiveLibraryTimeout(uint32 srcEid, uint256 timeout, address lib);
    event SetDefaultConfigForMessageLib(address lib, uint32 eid, uint32 version, uint256 gracePeriod, uint256 sendLimit);
    event SetSendLimit(address lib, uint32 eid, uint256 limit);
    event SetReceiveLimit(address lib, uint32 eid, uint256 limit);
    event SetMessageLibVersion(address lib, uint32 version, uint32 version2);

    function setSendLibrary(address _oapp, uint32 _dstEid, address _newLib) external;
    function setReceiveLibrary(address _oapp, uint32 _srcEid, address _newLib, uint256 _gracePeriod) external;
    function setReceiveLibraryTimeout(address _oapp, uint32 _srcEid, uint256 _timeout, address _lib) external;
    function setDefaultSendLibrary(uint32 _dstEid, address _newLib) external;
    function setDefaultReceiveLibrary(uint32 _srcEid, address _newLib, uint256 _gracePeriod) external;
    function setDefaultReceiveLibraryTimeout(uint32 _srcEid, uint256 _timeout, address _lib) external;
    function setDefaultConfigForMessageLib(address _lib, uint32 _eid, uint32 _version, uint256 _gracePeriod, uint256 _sendLimit) external;
    function setSendLimit(address _lib, uint32 _eid, uint256 _limit) external;
    function setReceiveLimit(address _lib, uint32 _eid, uint256 _limit) external;
    function setMessageLibVersion(address _lib, uint32 _version, uint32 _version2) external;
    function getSendLibrary(address _sender, uint32 _dstEid) external view returns (address lib);
    function getReceiveLibrary(address _receiver, uint32 _srcEid) external view returns (address lib, bool isDefault);
    function getReceiveLibraryTimeout(address _receiver, uint32 _srcEid) external view returns (uint256 timeout, address lib);
    function getDefaultSendLibrary(uint32 _dstEid) external view returns (address lib);
    function getDefaultReceiveLibrary(uint32 _srcEid) external view returns (address lib, bool isDefault);
    function getDefaultReceiveLibraryTimeout(uint32 _srcEid) external view returns (uint256 timeout, address lib);
    function getDefaultConfigForMessageLib(address _lib, uint32 _eid) external view returns (uint32 version, uint256 gracePeriod, uint256 sendLimit);
    function getSendLimit(address _lib, uint32 _eid) external view returns (uint256 limit);
    function getReceiveLimit(address _lib, uint32 _eid) external view returns (uint256 limit);
    function getMessageLibVersion(address _lib) external view returns (uint32 version, uint32 version2);
    function isRegisteredLibrary(address _lib) external view returns (bool);
    function isRegisteredEid(uint32 _eid) external view returns (bool);
}

interface IMessagingComposer {
    event ComposedMessageDelivered(address receiver, address composer, bytes32 guid, bytes message);
    event ComposedMessageReceived(address receiver, address composer, bytes32 guid, bytes message);
    event ComposerSet(address sender, address composer);

    function setComposer(address _composer) external;
    function getComposer(address _sender) external view returns (address composer);
    function lzCompose(address _from, address _to, bytes32 _guid, uint16 _version, bytes calldata _message, bytes calldata _extraData) external payable;
    function lzComposeAlert(address _from, address _to, address _executor, bytes32 _guid, uint16 _version, bytes calldata _message, bytes calldata _extraData, bytes calldata _reason) external;
    function deliver(address _composer, address _receiver, bytes32 _guid, bytes calldata _message) external;
    function payableNative() external view returns (address payable);
    function lzToken() external view returns (address);
}

interface IMessagingChannel {
    event SendMsgFailed(uint32 _srcEid, bytes32 _to, bytes32 _guid, bytes _payload);
    event PacketSent(bytes _payload, bytes _options, address _sendLibrary);
    event PacketDelivered(address _receiver, bytes32 _payloadHash);
    event PacketVerified(address _receiver, bytes32 _payloadHash);
    event InboundPacketNonce(uint64 _srcEid, bytes32 _sender, uint64 _nonce);
    event OutboundPacketNonce(uint64 _dstEid, address _sender, uint64 _nonce);

    function send(address _sender, uint32 _dstEid, bytes32 _to, bytes calldata _message, bytes calldata _options) external payable returns (MessagingReceipt memory receipt);
    function verify(address _receiver, uint32 _srcEid, bytes32 _sender, uint64 _nonce, bytes calldata _payload) external;
    function deliver(address _receiver, address _composer, bytes32 _guid, bytes calldata _message) external;
    function inboundNonce(address _receiver, uint32 _srcEid, bytes32 _sender) external view returns (uint64);
    function outboundNonce(address _sender, uint32 _dstEid, bytes32 _receiver) external view returns (uint64);
    function isInboundNonceUsed(address _receiver, uint32 _srcEid, bytes32 _sender, uint64 _nonce) external view returns (bool);
    function isOutboundNonceUsed(address _sender, uint32 _dstEid, bytes32 _receiver, uint64 _nonce) external view returns (bool);
    function isInboundPayloadHashUsed(address _receiver, bytes32 _payloadHash) external view returns (bool);
    function isOutboundPayloadHashUsed(address _sender, bytes32 _payloadHash) external view returns (bool);
    function getInboundPayloadHash(address _receiver, bytes32 _payloadHash) external view returns (bytes32);
    function getOutboundPayloadHash(address _sender, bytes32 _payloadHash) external view returns (bytes32);
    function getInboundNonce(address _receiver, uint32 _srcEid, bytes32 _sender) external view returns (uint64);
    function getOutboundNonce(address _sender, uint32 _dstEid, bytes32 _receiver) external view returns (uint64);
    function getInboundNonceUsed(address _receiver, uint32 _srcEid, bytes32 _sender, uint64 _nonce) external view returns (bool);
    function getOutboundNonceUsed(address _sender, uint32 _dstEid, bytes32 _receiver, uint64 _nonce) external view returns (bool);
    function getInboundPayloadHashUsed(address _receiver, bytes32 _payloadHash) external view returns (bool);
    function getOutboundPayloadHashUsed(address _sender, bytes32 _payloadHash) external view returns (bool);
}

interface IMessagingContext {
    function isSendingMessage() external view returns (bool);
    function isReceivingMessage() external view returns (bool);
    function sendingAddress() external view returns (address);
    function receivingAddress() external view returns (address);
}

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
    uint256 nativeFee;
    uint256 lzTokenFee;
}

struct Origin {
    uint32 srcEid;
    bytes32 sender;
    uint64 nonce;
}

interface ILayerZeroEndpointV2 is IMessageLibManager, IMessagingComposer, IMessagingChannel, IMessagingContext {
    event PacketSent(bytes encodedPayload, bytes options, address sendLibrary);

    event PacketVerified(Origin origin, address receiver, bytes32 payloadHash);

    event PacketDelivered(Origin origin, address receiver);

    event LzReceiveAlert(
        address receiver,
        address executor,
        Origin origin,
        bytes32 guid,
        uint256 gas,
        uint256 value,
        bytes message,
        bytes extraData,
        bytes reason
    );

    event LzTokenSet(address token);

    event DelegateSet(address sender, address delegate);

    function quote(MessagingParams calldata _params, address _sender) external view returns (MessagingFee memory);

    function send(
        MessagingParams calldata _params,
        address _refundAddress
    ) external payable returns (MessagingReceipt memory);

    function verify(Origin calldata _origin, address _receiver, bytes32 _payloadHash) external;

    function verifiable(Origin calldata _origin, address _receiver) external view returns (bool);

    function initializable(Origin calldata _origin, address _receiver) external view returns (bool);

    function lzReceive(
        Origin calldata _origin,
        address _receiver,
        bytes32 _guid,
        bytes calldata _message,
        bytes calldata _extraData
    ) external payable;

    function clear(address _oapp, Origin calldata _origin, bytes32 _guid, bytes calldata _message) external;

    function setLzToken(address _lzToken) external;

    function lzToken() external view returns (address);

    function nativeToken() external view returns (address);

    function setDelegate(address _delegate) external;
}