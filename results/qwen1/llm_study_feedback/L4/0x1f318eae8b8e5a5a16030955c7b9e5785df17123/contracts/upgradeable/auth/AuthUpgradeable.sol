// SPDX-License-Identifier: AGPL-3.0-only
pragma solidity >=0.8.0;

interface Authority {
    function canCall(address user, address target, bytes4 functionSig) external view returns (bool);
}

@program_id("AuthUpgradeab1e1111111111111111111111111111")
abstract contract AuthUpgradeable {
    bool private _initialized;
    bool private _initializing;

    address private _owner;
    address private _authority;
    address private _pendingOwner;

    event AUTH_OwnershipTransferred(address indexed previousOwner, address indexed newOwner);
    event AUTH_AuthorityUpdated(address indexed user, address indexed newAuthority);
    event AUTH_OwnershipTransferStarted(address indexed previousOwner, address indexed newOwner);

    modifier onlyInitializing() {
        require(_initializing || !_initialized, "Not initializing");
        _;
    }

    modifier requiresAuth() virtual {
        _checkAuth();
        _;
    }

    function _msgSender() internal view virtual returns (address) {
        return tx.accounts[0].key;
    }

    function __Auth_init(address owner_, address authority_) internal onlyInitializing {
        __Auth_init_unchained(owner_, authority_);
    }

    function __Auth_init_unchained(address owner_, address authority_) internal onlyInitializing {
        _owner = owner_;
        emit AUTH_OwnershipTransferred(address(0), owner_);
        _authority = authority_;
        emit AUTH_AuthorityUpdated(_msgSender(), authority_);
        _initialized = true;
    }

    function _checkAuth() internal view virtual {
        bytes4 sig = msg.sig;
        if (!isAuthorized(_msgSender(), sig)) {
            revert("AUTH_UNAUTHORIZED");
        }
    }

    function owner() public view virtual returns (address) {
        return _owner;
    }

    function authority() public view virtual returns (address) {
        return _authority;
    }

    function isAuthorized(address user, bytes4 functionSig) internal view virtual returns (bool) {
        address auth = authority();
        return (auth != address(0) && Authority(auth).canCall(user, address(this), functionSig)) || user == owner();
    }

    function setAuthority(address newAuthority) public virtual {
        bytes4 sig = msg.sig;
        require(_msgSender() == owner() || Authority(_authority).canCall(_msgSender(), address(this), sig), "Unauthorized");
        _authority = newAuthority;
        emit AUTH_AuthorityUpdated(_msgSender(), newAuthority);
    }

    function transferOwnership(address newOwner) public virtual requiresAuth {
        if (newOwner == address(0)) revert("AUTH_ZERO_ADDRESS");
        _pendingOwner = newOwner;
        emit AUTH_OwnershipTransferStarted(_msgSender(), newOwner);
    }

    function acceptOwnership() public virtual {
        if (_msgSender() != _pendingOwner) revert("AUTH_UNAUTHORIZED");
        address oldOwner = _owner;
        _owner = _pendingOwner;
        _pendingOwner = address(0);
        emit AUTH_OwnershipTransferred(oldOwner, _owner);
    }

    function pendingOwner() public view virtual returns (address) {
        return _pendingOwner;
    }
}