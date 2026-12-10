// SPDX-License-Identifier: MIT

pragma solidity ^0.8.20;

interface ILayerZeroEndpointV2 {
    function setDelegate(address _delegate) external;
}

interface IOAppCore {
    error InvalidDelegate();
    error NoPeer(uint32 eid);
    event PeerSet(uint32 eid, bytes32 peer);
}

contract Ownable {
    address private _owner;

    error OwnableUnauthorizedAccount(address account);

    constructor() {
        _owner = msg.sender;
    }

    modifier onlyOwner() {
        if (msg.sender != _owner) revert OwnableUnauthorizedAccount(msg.sender);
        _;
    }

    function owner() public view returns (address) {
        return _owner;
    }
}

abstract contract OAppCore is IOAppCore, Ownable {
    ILayerZeroEndpointV2 public endpoint;

    mapping(uint32 => bytes32) public peers;

    constructor(address _endpoint, address _delegate) {
        endpoint = ILayerZeroEndpointV2(_endpoint);

        if (_delegate == address(0)) revert InvalidDelegate();
        endpoint.setDelegate(_delegate);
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
        if (peer == bytes32(0)) revert NoPeer(_eid);
        return peer;
    }

    function setDelegate(address _delegate) public onlyOwner {
        endpoint.setDelegate(_delegate);
    }
}