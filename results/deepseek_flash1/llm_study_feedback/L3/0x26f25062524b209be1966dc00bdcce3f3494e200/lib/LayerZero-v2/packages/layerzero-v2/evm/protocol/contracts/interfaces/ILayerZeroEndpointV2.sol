// SPDX-License-Identifier: MIT

pragma solidity >=0.8.0;

interface IMessageLibManager {
    struct SetConfigParam {
        uint32 eid;
        uint32 configType;
        bytes config;
    }

    function getConfig(uint32 _eid, address _lib, uint32 _configType) external view returns (bytes memory);
    function getSendContext(address _sender, address _receiver) external view returns (uint32 dstEid, address sender);
    function isRegisteredLibrary(address _lib) external view returns (bool);
    function isRegisteredEid(uint32 _eid) external view returns (bool);
    function getDefaultSendLibrary(uint32 _eid) external view returns (address);
    function getDefaultReceiveLibrary(uint32 _eid) external view returns (address);
    function getDefaultReceiveLibraryTimeout(uint32 _eid) external view returns (address lib, uint256 expiry);
    function isDefaultSendLibrary(address _lib) external view returns (bool);
    function isDefaultReceiveLibrary(address _lib) external view returns (bool);
    function getSendLibrary(address _sender, uint32 _eid) external view returns (address lib);
    function getReceiveLibrary(address _receiver, uint32 _eid) external view returns (address lib, bool isDefault);
    function getReceiveLibraryTimeout(address _receiver, uint32 _eid) external view returns (address lib, uint256 expiry);
    function setConfig(address _oapp, address _lib, SetConfigParam[] calldata _params) external;
    function setDefaultSendLibrary(uint32 _eid, address _newLib) external;
    function setDefaultReceiveLibrary(uint32 _eid, address _newLib, uint256 _gracePeriod) external;
    function setSendLibrary(address _oapp, uint32 _eid, address _newLib) external;
    function setReceiveLibrary(address _oapp, uint32 _eid, address _newLib, uint256 _gracePeriod) external;
    function setReceiveLibraryTimeout(address _oapp, uint32 _eid, address _lib, uint256 _expiry) external;
    function setDefaultReceiveLibraryTimeout(uint32 _eid, address _lib, uint256 _expiry) external;
    function isSupportedEid(uint32 _eid) external view returns (bool);
    function isSupportingLib(uint32 _eid, address _lib) external view returns (bool);
    function setDefaultSendLibrary(uint32 _eid, address _newLib, uint256 _gracePeriod) external;
    function registerLibrary(address _lib) external;
    function setDelegate(address _delegate) external;
}

interface IMessagingComposer {
    event ComposedMessageDelivered(address receiver, address composer, bytes32 guid, bytes message);
    event ComposedMessageReceived(address receiver, address composer, bytes32 guid);
    event ComposerMessageDelivered(address sender, address receiver, address composer, bytes32 guid, bytes message);
    event ComposerMessageReceived(address sender, address receiver, address composer, bytes32 guid);

    function compose(address _sender, address _receiver, bytes32 _guid, bytes calldata _message) external payable;
    function lzCompose(address _receiver, address _composer, bytes32 _guid, bytes calldata _message, bytes calldata _extraData) external payable;
    function deliver(address _composer, address _receiver, bytes32 _guid, bytes calldata _message) external;
    function lzComposeAlert(address _receiver, address _composer, bytes32 _guid, uint256 _gas, uint256 _value, bytes memory _message, bytes memory _extraData, bytes memory _reason) external;
}

interface IMessagingChannel {
    event PacketSent(bytes encodedPayload, bytes options, address sendLibrary);
    event PacketVerified(Origin origin, address receiver, bytes32 payloadHash);
    event PacketDelivered(Origin origin, address receiver);
    event LzReceiveAlert(address receiver, address executor, Origin origin, bytes32 guid, uint256 gas, uint256 value, bytes message, bytes extraData, bytes reason);

    function send(MessagingParams calldata _params, address _refundAddress) external payable returns (MessagingReceipt memory);
    function verify(Origin calldata _origin, address _receiver, bytes32 _payloadHash) external;
    function verifiable(Origin calldata _origin, address _receiver) external view returns (bool);
    function initializable(Origin calldata _origin, address _receiver) external view returns (bool);
    function lzReceive(Origin calldata _origin, address _receiver, bytes32 _guid, bytes calldata _message, bytes calldata _extraData) external payable;
    function clear(address _oapp, Origin calldata _origin, bytes32 _guid, bytes calldata _message) external;
    function nonce(uint32 _eid, bytes32 _sender) external view returns (uint64);
    function nextGuid(address _sender, uint32 _dstEid, bytes32 _receiver) external view returns (bytes32);
    function inboundNonce(address _receiver, uint32 _srcEid, bytes32 _sender) external view returns (uint64);
    function outboundNonce(address _sender, uint32 _dstEid, bytes32 _receiver) external view returns (uint64);
    function quote(MessagingParams calldata _params, address _sender) external view returns (MessagingFee memory);
}

interface IMessagingContext {
    function isSendingMessage() external view returns (bool);
    function isReceivingMessage() external view returns (bool);
    function sendContext() external view returns (uint32 dstEid, address sender);
    function receiveContext() external view returns (Origin memory origin);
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