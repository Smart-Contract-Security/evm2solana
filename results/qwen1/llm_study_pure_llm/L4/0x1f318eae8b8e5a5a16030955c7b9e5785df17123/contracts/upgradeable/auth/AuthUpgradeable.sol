// SPDX-License-Identifier: AGPL-3.0-only
pragma solidity >=0.8.0;

interface Authority {
    function canCall(address user, address target, bytes4 functionSig) external view returns (bool);
}

abstract contract AuthUpgradeable {
    event AUTH_OwnershipTransferred(address indexed previousOwner, address indexed newOwner);
    event AUTH_AuthorityUpdated(address indexed user, Authority indexed newAuthority);
    event AUTH_OwnershipTransferStarted(address indexed previousOwner, address indexed newOwner);

    error AUTH_UNAUTHORIZED();
    error AUTH_ZERO_ADDRESS();

    address private _owner;
    Authority private _authority;
    address private _pendingOwner;
    bool private _initialized;

    modifier onlyInitializing() {
        require(!_initialized, "Already initialized");
        _;
    }

    modifier requiresAuth() virtual {
        _checkAuth();
        _;
    }

    function _msgSender() internal view virtual returns (address) {
        return msg.sender;
    }

    function __Auth_init(address owner_, Authority authority_) internal onlyInitializing {
        __Auth_init_unchained(owner_, authority_);
    }

    function __Auth_init_unchained(address owner_, Authority authority_) internal onlyInitializing {
        _initialized = true;
        _owner = owner_;
        emit AUTH_OwnershipTransferred(address(0), owner_);
        _authority = authority_;
        emit AUTH_AuthorityUpdated(_msgSender(), authority_);
    }

    function _checkAuth() internal view virtual {
        if (!isAuthorized(_msgSender(), msg.sig)) {
            revert AUTH_UNAUTHORIZED();
        }
    }

    function owner() public view virtual returns (address) {
        return _owner;
    }

    function authority() public view virtual returns (Authority) {
        return _authority;
    }

    function isAuthorized(address user, bytes4 functionSig) internal view virtual returns (bool) {
        Authority auth = authority();
        return (address(auth) != address(0) && auth.canCall(user, address(this), functionSig)) || user == owner();
    }

    function setAuthority(Authority newAuthority) public virtual {
        require(_msgSender() == owner() || _authority.canCall(_msgSender(), address(this), msg.sig));
        _authority = newAuthority;
        emit AUTH_AuthorityUpdated(_msgSender(), newAuthority);
    }

    function transferOwnership(address newOwner) public virtual requiresAuth {
        if (newOwner == address(0)) revert AUTH_ZERO_ADDRESS();
        _pendingOwner = newOwner;
        emit AUTH_OwnershipTransferStarted(_msgSender(), newOwner);
    }

    function acceptOwnership() public virtual {
        if (_msgSender() != _pendingOwner) revert AUTH_UNAUTHORIZED();
        address oldOwner = _owner;
        _owner = _pendingOwner;
        _pendingOwner = address(0);
        emit AUTH_OwnershipTransferred(oldOwner, _owner);
    }

    function pendingOwner() public view virtual returns (address) {
        return _pendingOwner;
    }
}