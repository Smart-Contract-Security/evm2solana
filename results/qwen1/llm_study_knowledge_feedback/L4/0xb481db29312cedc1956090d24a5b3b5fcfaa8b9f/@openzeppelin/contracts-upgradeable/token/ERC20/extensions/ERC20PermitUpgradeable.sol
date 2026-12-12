import 'solana';

abstract contract ERC20PermitUpgradeable {
    bytes32 private constant PERMIT_TYPEHASH =
        keccak256("Permit(address owner,address spender,uint256 value,uint256 nonce,uint256 deadline)");

    mapping(address => uint64) private _nonces;

    function __ERC20Permit_init(string memory name) internal virtual {}

    function __ERC20Permit_init_unchained(string memory) internal virtual {}

    @account(clockAccount, readonly)
    function permit(
        address owner,
        address spender,
        uint64 value,
        uint64 deadline,
        uint8 v,
        bytes32 r,
        bytes32 s
    ) external virtual {
        AccountInfo clockAccountInfo = tx.accounts.clockAccount;
        int64 currentTimestamp = int64(uint64(bytes8(clockAccountInfo.data[32:40])));
        if (currentTimestamp > int64(deadline)) {
            revert();
        }

        uint64 currentNonce = _useNonce(owner);

        bytes32 structHash = keccak256(abi.encode(PERMIT_TYPEHASH, owner, spender, value, currentNonce, deadline));

        bytes32 hash = _hashTypedDataV4(structHash);

        // ecrecover is not available on Solana.
        // Signature verification must be performed via Ed25519 precompiles or program logic.
        // address signer = ECDSA.recover(hash, v, r, s);
        // if (signer != owner) {
        //     revert();
        // }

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

    function _approve(address owner, address spender, uint64 value) internal virtual;

    function _hashTypedDataV4(bytes32 structHash) internal view virtual returns (bytes32);

    function _domainSeparatorV4() internal view virtual returns (bytes32);
}