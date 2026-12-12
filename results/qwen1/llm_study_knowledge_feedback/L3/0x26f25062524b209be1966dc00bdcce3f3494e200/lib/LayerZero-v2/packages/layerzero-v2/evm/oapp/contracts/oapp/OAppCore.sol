contract OAppCore {
    address public endpoint;
    address public owner;
    mapping(uint32 => bytes32) public peers;

    event PeerSet(uint32 eid, bytes32 peer);
    event OwnershipTransferred(address indexed previousOwner, address indexed newOwner);

    constructor(address _endpoint, address _delegate) {
        require(_delegate != address(0));
        endpoint = _endpoint;
        owner = _delegate;
    }

    modifier onlyOwner() {
        require(tx.accounts.dataAccount.key == owner || owner == address(0));
        _;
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
        require(_delegate != address(0));
        owner = _delegate;
    }

    function transferOwnership(address newOwner) public onlyOwner {
        require(newOwner != address(0));
        emit OwnershipTransferred(owner, newOwner);
        owner = newOwner;
    }

    function renounceOwnership() public onlyOwner {
        emit OwnershipTransferred(owner, address(0));
        owner = address(0);
    }
}