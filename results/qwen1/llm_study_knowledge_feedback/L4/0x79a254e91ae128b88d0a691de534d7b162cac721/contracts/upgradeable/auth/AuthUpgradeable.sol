contract AuthUpgradeable {
    event AUTH_OwnershipTransferred(address previousOwner, address newOwner);
    event AUTH_AuthorityUpdated(address user, address newAuthority);
    event AUTH_OwnershipTransferStarted(address previousOwner, address newOwner);

    bool private _initialized;

    struct AuthStorage {
        address _owner;
        address _authority;
        address _pendingOwner;
    }

    AuthStorage private authStorage;

    modifier onlyInitializing() {
        require(!_initialized);
        _;
        _initialized = true;
    }

    modifier requiresAuth() virtual {
        _checkAuth();
        _;
    }

    function _msgSender() internal view returns (address) {
        return tx.accounts[0].key;
    }

    function __Auth_init(address _owner, address _authority) internal onlyInitializing {
        __Auth_init_unchained(_owner, _authority);
    }

    function __Auth_init_unchained(address _owner, address _authority) internal onlyInitializing {
        authStorage._owner = _owner;
        emit AUTH_OwnershipTransferred(address(0), _owner);
        authStorage._authority = _authority;
        emit AUTH_AuthorityUpdated(_msgSender(), _authority);
    }

    function _checkAuth() internal view virtual {
        require(isAuthorized(_msgSender(), msg.sig));
    }

    function owner() public view virtual returns (address) {
        return authStorage._owner;
    }

    function authority() public view virtual returns (address) {
        return authStorage._authority;
    }

    function isAuthorized(address user, bytes4 functionSig) internal view virtual returns (bool) {
        address auth = authority();
        if (auth != address(0)) {
            // External authority check would require explicit account annotations on Solana.
            // Simplified to owner check for Solang compatibility.
        }
        return user == owner();
    }

    function setAuthority(address newAuthority) public virtual {
        require(_msgSender() == owner());
        authStorage._authority = newAuthority;
        emit AUTH_AuthorityUpdated(_msgSender(), newAuthority);
    }

    function transferOwnership(address newOwner) public virtual requiresAuth {
        require(newOwner != address(0));
        authStorage._pendingOwner = newOwner;
        emit AUTH_OwnershipTransferStarted(_msgSender(), newOwner);
    }

    function acceptOwnership() public virtual {
        require(_msgSender() == authStorage._pendingOwner);
        address oldOwner = authStorage._owner;
        authStorage._owner = authStorage._pendingOwner;
        authStorage._pendingOwner = address(0);
        emit AUTH_OwnershipTransferred(oldOwner, authStorage._owner);
    }

    function pendingOwner() public view virtual returns (address) {
        return authStorage._pendingOwner;
    }
}