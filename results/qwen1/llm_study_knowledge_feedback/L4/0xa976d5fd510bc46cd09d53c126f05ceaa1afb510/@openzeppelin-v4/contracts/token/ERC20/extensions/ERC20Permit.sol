abstract contract ERC20Permit {
    mapping(address => uint64) private _nonces;

    bytes32 private constant _PERMIT_TYPEHASH =
        sha256("Permit(address owner,address spender,uint256 value,uint256 nonce,uint256 deadline)");

    bytes32 private _PERMIT_TYPEHASH_DEPRECATED_SLOT;

    string private _name;

    constructor(string memory name) {
        _name = name;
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
        require(false);
    }

    function nonces(address owner) public view virtual returns (uint64) {
        return _nonces[owner];
    }

    function DOMAIN_SEPARATOR() external view virtual returns (bytes32) {
        return bytes32(0);
    }

    function _useNonce(address owner) internal virtual returns (uint64 current) {
        current = _nonces[owner];
        _nonces[owner] = current + 1;
    }

    function _approve(address owner, address spender, uint64 value) internal virtual;
}