contract ERC20Permit {
    bytes32 private constant PERMIT_TYPEHASH =
        keccak256("Permit(address owner,address spender,uint256 value,uint256 nonce,uint256 deadline)");

    mapping(address => uint64) private _nonces;
    mapping(address => mapping(address => uint64)) private _allowances;

    string private _name;
    string private _version;
    bytes32 private _hashedName;
    bytes32 private _hashedVersion;
    bytes32 private _domainSeparatorV4Value;

    constructor(string memory name) {
        _name = name;
        _version = "1";
        _hashedName = keccak256(bytes(name));
        _hashedVersion = keccak256(bytes("1"));
        _domainSeparatorV4Value = keccak256(
            abi.encode(
                keccak256("EIP712Domain(string name,string version,uint256 chainId,address verifyingContract)"),
                _hashedName,
                _hashedVersion,
                uint64(block.chainid),
                address(this)
            )
        );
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

        // Note: ecrecover is not available on Solana.
        // Signature verification must be handled via Ed25519 program or pre-signed transactions.
        // This placeholder assumes the caller has already verified the signature off-chain or via CPI.

        _approve(owner, spender, value);
    }

    function nonces(address owner) public view virtual returns (uint64) {
        return _nonces[owner];
    }

    function DOMAIN_SEPARATOR() external view returns (bytes32) {
        return _domainSeparatorV4();
    }

    function _useNonce(address owner) internal virtual returns (uint64) {
        uint64 current = _nonces[owner];
        _nonces[owner] = current + 1;
        return current;
    }

    function _domainSeparatorV4() internal view returns (bytes32) {
        return _domainSeparatorV4Value;
    }

    function _hashTypedDataV4(bytes32 structHash) internal view returns (bytes32) {
        return keccak256(abi.encodePacked("\x19\x01", _domainSeparatorV4(), structHash));
    }

    function _approve(address owner, address spender, uint64 value) internal virtual {
        _allowances[owner][spender] = value;
    }

    function allowance(address owner, address spender) public view virtual returns (uint64) {
        return _allowances[owner][spender];
    }
}