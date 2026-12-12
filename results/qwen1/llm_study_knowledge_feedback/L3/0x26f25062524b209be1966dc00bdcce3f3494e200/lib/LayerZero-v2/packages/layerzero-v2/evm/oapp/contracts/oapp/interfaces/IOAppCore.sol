interface ILayerZeroEndpointV2 {
}

interface IOAppCore {
    event PeerSet(uint32 eid, bytes32 peer);

    function oAppVersion() external view returns (uint64 senderVersion, uint64 receiverVersion);

    function endpoint() external view returns (ILayerZeroEndpointV2 iEndpoint);

    function peers(uint32 _eid) external view returns (bytes32 peer);

    function setPeer(uint32 _eid, bytes32 _peer) external;

    function setDelegate(address _delegate) external;
}