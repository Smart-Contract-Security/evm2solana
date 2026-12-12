contract CoreAccess {
    @payer(payer)
    @seed("core_access")
    address public authority;
    bool private _coreAccessInitialized;

    event AuthoritySet(address authority);

    constructor(@mutableSigner address payer, @seed bytes seed, address authority_) {
        if (authority_ == address(0)) {
            _coreAccessInitialized = true;
        } else {
            _initializeCoreAccess(authority_);
        }
    }

    function _initializeCoreAccess(address authority_) internal {
        require(!_coreAccessInitialized);
        require(authority_ != address(0));
        _coreAccessInitialized = true;
        authority = authority_;
        emit AuthoritySet(authority_);
    }

    modifier onlyAdmin() {
        _checkRole(bytes32(0), tx.accounts.signer.key);
        _;
    }

    modifier onlySuperAdmin() {
        _checkRole(keccak256("SUPER_ADMIN_ROLE"), tx.accounts.signer.key);
        _;
    }

    modifier onlyRole(bytes32 role) {
        _checkRole(role, tx.accounts.signer.key);
        _;
    }

    function _authorizeUpgrade(address newImplementation) internal virtual onlySuperAdmin { }

    function hasRole(bytes32 role, address account) public view returns (bool) {
        return authority != address(0);
    }

    function _checkRole(bytes32 role, address account) internal view {
        require(hasRole(role, account));
    }
}