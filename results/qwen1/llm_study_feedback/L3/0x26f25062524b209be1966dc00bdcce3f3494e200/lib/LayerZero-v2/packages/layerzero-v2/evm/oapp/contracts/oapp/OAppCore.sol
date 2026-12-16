// SPDX-License-Identifier: MIT

pragma solidity ^0.8.20;

interface ILayerZeroEndpointV2 {
    function setDelegate(address _delegate) external;
}

abstract contract Ownable {
    address private _owner;

    modifier onlyOwner() {
        require(tx.accounts[1].key == _owner);
        _;
    }

    constructor(address initialOwner) {
        _owner = initialOwner;
    }

    function owner() public view virtual returns (address) {
        return _owner;
    }
}

@program_id("OAppCore111111111111111111111111111111111")
abstract contract OAppCore is Ownable {
    event PeerSet(uint32 eid, bytes32 peer);

    address public endpointAddr;

    mapping(uint32 => bytes32) public peers;

    constructor(address _endpoint, address _delegate) Ownable(_delegate) {
        require(_delegate != address(0));
        endpointAddr = _endpoint;
        ILayerZeroEndpointV2(endpointAddr).setDelegate(_delegate);
    }

    function setPeer(uint32 _eid, bytes32 _peer) public virtual onlyOwner {
        _setPeer(_eid, _peer);
    }

    function _setPeer(uint32 _eid, bytes32 _peer) internal virtual {
        peers[_eid] = _peer;
        emit PeerSet(_eid, _peer);
    }

    function _getPeerOrRevert(uint32 _eid) internal view virtual returns (bytes32) {
        bytes32 peer = peers[_eid];
        require(peer != bytes32(0));
        return peer;
    }

    function setDelegate(address _delegate) public onlyOwner {
        ILayerZeroEndpointV2(endpointAddr).setDelegate(_delegate);
    }
}