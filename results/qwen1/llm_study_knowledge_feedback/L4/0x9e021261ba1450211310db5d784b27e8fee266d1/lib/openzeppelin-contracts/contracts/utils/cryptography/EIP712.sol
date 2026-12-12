contract EIP712 {
    bytes32 private constant TYPE_HASH =
        keccak256("EIP712Domain(string name,string version,uint256 chainId,address verifyingContract)");

    bytes32 private _cachedDomainSeparator;
    uint64 private _cachedChainId;
    address private _cachedThis;

    bytes32 private _hashedName;
    bytes32 private _hashedVersion;

    string private _nameStr;
    string private _versionStr;

    constructor(string memory name, string memory version) {
        _nameStr = name;
        _versionStr = version;
        _hashedName = keccak256(bytes(name));
        _hashedVersion = keccak256(bytes(version));

        _cachedChainId = uint64(block.number);
        _cachedDomainSeparator = _buildDomainSeparator();
        _cachedThis = tx.accounts.dataAccount.key;
    }

    function _domainSeparatorV4() internal view returns (bytes32) {
        if (tx.accounts.dataAccount.key == _cachedThis && uint64(block.number) == _cachedChainId) {
            return _cachedDomainSeparator;
        } else {
            return _buildDomainSeparator();
        }
    }

    function _buildDomainSeparator() private view returns (bytes32) {
        return keccak256(abi.encode(TYPE_HASH, _hashedName, _hashedVersion, uint64(block.number), tx.accounts.dataAccount.key));
    }

    function _hashTypedDataV4(bytes32 structHash) internal view virtual returns (bytes32) {
        bytes32 domainSep = _domainSeparatorV4();
        return keccak256(abi.encodePacked("\x19\x01", domainSep, structHash));
    }

    function eip712Domain()
        public
        view
        virtual
        returns (
            bytes1 fields,
            string memory name,
            string memory version,
            uint64 chainId,
            address verifyingContract,
            bytes32 salt,
            uint64[] memory extensions
        )
    {
        return (
            hex"0f",
            _EIP712Name(),
            _EIP712Version(),
            uint64(block.number),
            tx.accounts.dataAccount.key,
            bytes32(0),
            new uint64[](0)
        );
    }

    function _EIP712Name() internal view returns (string memory) {
        return _nameStr;
    }

    function _EIP712Version() internal view returns (string memory) {
        return _versionStr;
    }
}