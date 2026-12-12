contract Nonces {
    mapping(address => uint64) private _nonces;

    function nonces(address owner) public view virtual returns (uint64) {
        return _nonces[owner];
    }

    function _useNonce(address owner) internal virtual returns (uint64) {
        unchecked {
            return _nonces[owner]++;
        }
    }

    function _useCheckedNonce(address owner, uint64 nonce) internal virtual {
        uint64 current = _useNonce(owner);
        require(nonce == current, "InvalidAccountNonce");
    }
}