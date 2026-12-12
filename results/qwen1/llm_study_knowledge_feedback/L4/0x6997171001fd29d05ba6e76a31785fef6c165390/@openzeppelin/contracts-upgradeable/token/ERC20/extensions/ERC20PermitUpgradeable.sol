contract ERC20PermitUpgradeable {
    bytes32 private constant PERMIT_TYPEHASH =
        keccak256("Permit(address owner,address spender,uint256 value,uint256 nonce,uint256 deadline)");

    mapping(address => uint64) private _nonces;
    mapping(address => mapping(address => uint64)) private _allowances;

    function __ERC20Permit_init(string memory name) internal {
    }

    function __ERC20Permit_init_unchained(string memory) internal {
    }

    function permit(
        address owner,
        address spender,
        uint64 value,
        uint64 deadline,
        uint8 v,
        bytes32 r,
        bytes32 s
    ) public virtual {
        require(block.timestamp <= deadline);

        uint64 currentNonce = _useNonce(owner);

        bytes32 structHash = keccak256(abi.encode(PERMIT_TYPEHASH, owner, spender, value, currentNonce, deadline));

        bytes32 hash = _hashTypedDataV4(structHash);

        address signer = ecrecover(hash, v, r, s);
        require(signer == owner);

        _approve(owner, spender, value);
    }

    function nonces(address owner) public view virtual returns (uint64) {
        return _nonces[owner];
    }

    function DOMAIN_SEPARATOR() external view virtual returns (bytes32) {
        return _domainSeparatorV4();
    }

    function _useNonce(address owner) internal virtual returns (uint64) {
        uint64 current = _nonces[owner];
        _nonces[owner] = current + 1;
        return current;
    }

    function _approve(address owner, address spender, uint64 value) internal virtual {
        _allowances[owner][spender] = value;
    }

    function _hashTypedDataV4(bytes32 structHash) internal view virtual returns (bytes32) {
        return keccak256(abi.encodePacked("\x19\x01", _domainSeparatorV4(), structHash));
    }

    function _domainSeparatorV4() internal view virtual returns (bytes32) {
        return bytes32(0);
    }
}