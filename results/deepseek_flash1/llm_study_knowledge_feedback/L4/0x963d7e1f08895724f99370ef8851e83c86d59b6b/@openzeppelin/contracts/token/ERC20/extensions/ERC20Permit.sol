// SPDX-License-Identifier: MIT
// OpenZeppelin Contracts (last updated v5.5.0) (token/ERC20/extensions/ERC20Permit.sol)

/**
 * @dev Implementation of the ERC-20 Permit extension allowing approvals to be made via signatures, as defined in
 * https://eips.ethereum.org/EIPS/eip-2612[ERC-2612].
 *
 * Adds the {permit} method, which can be used to change an account's ERC-20 allowance (see {IERC20-allowance}) by
 * presenting a message signed by the account. By not relying on `{IERC20-approve}`, the token holder account doesn't
 * need to send a transaction, and thus is not required to hold Ether at all.
 */
abstract contract ERC20Permit {
    bytes32 private constant PERMIT_TYPEHASH =
        keccak256("Permit(address owner,address spender,uint256 value,uint256 nonce,uint256 deadline)");

    // Storage for nonces
    mapping(address => uint256) private _nonces;

    // Domain separator
    bytes32 private _domainSeparator;

    /**
     * @dev Initializes the domain separator using the `name` parameter, and setting `version` to `"1"`.
     *
     * It's a good idea to use the same `name` that is defined as the ERC-20 token name.
     */
    constructor(string memory name) {
        _domainSeparator = _calculateDomainSeparator(name, "1");
    }

    /**
     * @dev Permit function allowing approvals to be made via signatures.
     */
    function permit(
        address owner,
        address spender,
        uint256 value,
        uint256 deadline,
        uint8 v,
        bytes32 r,
        bytes32 s
    ) public virtual {
        if (block.timestamp > deadline) {
            revert("ERC2612ExpiredSignature");
        }

        bytes32 structHash = keccak256(abi.encode(PERMIT_TYPEHASH, owner, spender, value, _useNonce(owner), deadline));

        bytes32 hash = _hashTypedDataV4(structHash);

        address signer = _recoverSigner(hash, v, r, s);
        if (signer != owner) {
            revert("ERC2612InvalidSigner");
        }

        _approve(owner, spender, value);
    }

    /**
     * @dev Returns the current nonce for `owner`.
     */
    function nonces(address owner) public view virtual returns (uint256) {
        return _nonces[owner];
    }

    /**
     * @dev Returns the domain separator for the current chain.
     */
    function DOMAIN_SEPARATOR() external view returns (bytes32) {
        return _domainSeparator;
    }

    /**
     * @dev Consumes a nonce.
     */
    function _useNonce(address owner) internal virtual returns (uint256) {
        unchecked {
            return _nonces[owner]++;
        }
    }

    /**
     * @dev Returns the domain separator, calculating it if necessary.
     */
    function _domainSeparatorV4() internal view returns (bytes32) {
        return _domainSeparator;
    }

    /**
     * @dev Calculates the EIP-712 domain separator.
     */
    function _calculateDomainSeparator(string memory name, string memory version) internal view returns (bytes32) {
        bytes32 hashedName = keccak256(bytes(name));
        bytes32 hashedVersion = keccak256(bytes(version));
        
        return keccak256(
            abi.encode(
                keccak256("EIP712Domain(string name,string version,uint256 chainId,address verifyingContract)"),
                hashedName,
                hashedVersion,
                uint256(0), // chainId is not available on Solana
                address(this)
            )
        );
    }

    /**
     * @dev Returns the hash of the fully encoded EIP-712 message for this domain.
     */
    function _hashTypedDataV4(bytes32 structHash) internal view virtual returns (bytes32) {
        return keccak256(abi.encodePacked("\x19\x01", _domainSeparatorV4(), structHash));
    }

    /**
     * @dev Recover the signer address from a signature.
     * Note: Solana does not support ecrecover, so this is a placeholder that must be
     * implemented by the derived contract or replaced with a Solana-compatible signature verification.
     */
    function _recoverSigner(bytes32 hash, uint8 v, bytes32 r, bytes32 s) internal pure virtual returns (address) {
        // This is a placeholder - actual implementation would need Solana-specific signature verification
        // Since Solana uses ed25519 signatures, this needs to be adapted
        revert("SignatureVerificationNotSupported");
    }

    /**
     * @dev Approve function - must be implemented by the derived contract.
     */
    function _approve(address owner, address spender, uint256 value) internal virtual;
}