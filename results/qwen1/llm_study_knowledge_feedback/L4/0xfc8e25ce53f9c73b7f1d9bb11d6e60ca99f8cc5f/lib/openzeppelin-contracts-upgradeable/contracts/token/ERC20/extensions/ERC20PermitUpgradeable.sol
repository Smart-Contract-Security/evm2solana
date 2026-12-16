import 'solana';

@program_id("ERC20PermitUpgradeab1e11111111111111111111111111111")
abstract contract ERC20PermitUpgradeable {
    bytes32 private constant PERMIT_TYPEHASH =
        keccak256("Permit(address owner,address spender,uint256 value,uint256 nonce,uint256 deadline)");

    mapping(address => uint64) private _nonces;
    string private _name;
    string private _version;
    bytes32 private _hashedName;
    bytes32 private _hashedVersion;
    bytes32 private _cachedDomainSeparator;
    uint64 private _cachedChainId;
    address private _cachedThis;

    mapping(address => mapping(address => uint64)) internal _allowances;

    function __ERC20Permit_init(string memory name) internal virtual {
        _name = name;
        _version = "1";
        _hashedName = keccak256(bytes(name));
        _hashedVersion = keccak256(bytes("1"));
        _cachedChainId = uint64(block.chainid);
        _cachedDomainSeparator = _buildDomainSeparator();
        _cachedThis = address(this);
    }

    function __ERC20Permit_init_unchained(string memory) internal virtual {}

    function permit(
        @mutableSigner address owner,
        address spender,
        uint64 value,
        uint64 deadline,
        uint8 v,
        bytes32 r,
        bytes32 s
    ) public virtual {
        if (block.timestamp > deadline) {
            revert();
        }

        uint64 currentNonce = _useNonce(owner);

        bytes32 structHash = keccak256(abi.encode(PERMIT_TYPEHASH, owner, spender, value, currentNonce, deadline));

        bytes32 hash = _hashTypedDataV4(structHash);

        address signer = ecrecover(hash, v, r, s);
        if (signer != owner) {
            revert();
        }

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

    function _domainSeparatorV4() internal view returns (bytes32) {
        if (address(this) == _cachedThis && uint64(block.chainid) == _cachedChainId) {
            return _cachedDomainSeparator;
        } else {
            return _buildDomainSeparator();
        }
    }

    function _buildDomainSeparator() private view returns (bytes32) {
        return keccak256(
            abi.encode(
                keccak256("EIP712Domain(string name,string version,uint256 chainId,address verifyingContract)"),
                _hashedName,
                _hashedVersion,
                uint64(block.chainid),
                address(this)
            )
        );
    }

    function _hashTypedDataV4(bytes32 structHash) internal view virtual returns (bytes32) {
        return keccak256(abi.encodePacked("\x19\x01", _domainSeparatorV4(), structHash));
    }
}