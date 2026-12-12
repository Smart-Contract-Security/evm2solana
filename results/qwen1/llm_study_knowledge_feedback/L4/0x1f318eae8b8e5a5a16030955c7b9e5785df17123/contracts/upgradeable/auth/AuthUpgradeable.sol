contract AuthUpgradeable {
    event AUTH_OwnershipTransferred(address previousOwner, address newOwner);
    event AUTH_AuthorityUpdated(address user, Authority newAuthority);
    event AUTH_OwnershipTransferStarted(address previousOwner, address newOwner);

    address private _owner;
    Authority private _authority;
    address private _pendingOwner;
    bool private _initialized;

    modifier onlyInitializing() {
        require(!_initialized);
        _;
    }

    modifier requiresAuth() virtual {
        _checkAuth();
        _;
    }

    function __Auth_init(address initOwner, Authority initAuthority) internal onlyInitializing {
        __Auth_init_unchained(initOwner, initAuthority);
    }

    function __Auth_init_unchained(address initOwner, Authority initAuthority) internal onlyInitializing {
        _initialized = true;
        _owner = initOwner;
        emit AUTH_OwnershipTransferred(address(0), initOwner);
        _authority = initAuthority;
    }

    function _msgSender() internal view returns (address) {
        return tx.accounts.dataAccount.key;
    }

    function _checkAuth() internal view virtual {
        require(isAuthorized(_msgSender(), msg.sig));
    }

    function owner() public view virtual returns (address) {
        return _owner;
    }

    function authority() public view virtual returns (Authority) {
        return _authority;
    }

    function isAuthorized(address user, bytes4 functionSig) internal view virtual returns (bool) {
        Authority auth = authority();
        if (address(auth) != address(0)) {
            if (auth.canCall(user, address(this), functionSig)) {
                return true;
            }
        }
        return user == owner();
    }

    function setAuthority(Authority newAuthority) public virtual {
        require(_msgSender() == owner() || address(_authority) != address(0) && _authority.canCall(_msgSender(), address(this), msg.sig));
        _authority = newAuthority;
        emit AUTH_AuthorityUpdated(_msgSender(), newAuthority);
    }

    function transferOwnership(address newOwner) public virtual requiresAuth {
        require(newOwner != address(0));
        _pendingOwner = newOwner;
        emit AUTH_OwnershipTransferStarted(_msgSender(), newOwner);
    }

    function acceptOwnership() public virtual {
        require(_msgSender() == _pendingOwner);
        address oldOwner = _owner;
        _owner = _pendingOwner;
        _pendingOwner = address(0);
        emit AUTH_OwnershipTransferred(oldOwner, _owner);
    }

    function pendingOwner() public view virtual returns (address) {
        return _pendingOwner;
    }
}

interface Authority {
    function canCall(address user, address target, bytes4 functionSig) external view returns (bool);
}