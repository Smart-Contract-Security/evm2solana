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

    struct AuthStorage {
        address _owner;
        Authority _authority;
        address _pendingOwner;
        bool _initialized;
    }

    AuthStorage private authStorage;

    modifier onlyInitializing() {
        require(!authStorage._initialized, "Already initialized");
        _;
    }

    function __Auth_init(address _owner, Authority _authority) internal onlyInitializing {
        __Auth_init_unchained(_owner, _authority);
        authStorage._initialized = true;
    }

    function __Auth_init_unchained(address _owner, Authority _authority) internal onlyInitializing {
        authStorage._owner = _owner;
        emit AUTH_OwnershipTransferred(address(0), _owner);
        authStorage._authority = _authority;
        emit AUTH_AuthorityUpdated(msg.sender, _authority);
    }

    modifier requiresAuth() virtual {
        _checkAuth();
        _;
    }

    function _checkAuth() internal view virtual {
        if (!isAuthorized(msg.sender, msg.sig)) {
            revert AUTH_UNAUTHORIZED();
        }
    }

    function owner() public view virtual returns (address) {
        return authStorage._owner;
    }

    function authority() public view virtual returns (Authority) {
        return authStorage._authority;
    }

    function isAuthorized(address user, bytes4 functionSig) internal view virtual returns (bool) {
        Authority auth = authority();
        return (address(auth) != address(0) && auth.canCall(user, address(this), functionSig)) || user == owner();
    }

    function setAuthority(Authority newAuthority) public virtual {
        // We check if the caller is the owner first because we want to ensure they can
        // always swap out the authority even if it's reverting or using up a lot of gas.
        require(msg.sender == owner() || authStorage._authority.canCall(msg.sender, address(this), msg.sig));

        authStorage._authority = newAuthority;

        emit AUTH_AuthorityUpdated(msg.sender, newAuthority);
    }

    function transferOwnership(address newOwner) public virtual requiresAuth {
        if (newOwner == address(0)) revert AUTH_ZERO_ADDRESS();

        authStorage._pendingOwner = newOwner;

        emit AUTH_OwnershipTransferStarted(msg.sender, newOwner);
    }

    function acceptOwnership() public virtual {
        if (msg.sender != authStorage._pendingOwner) revert AUTH_UNAUTHORIZED();

        address oldOwner = authStorage._owner;
        authStorage._owner = authStorage._pendingOwner;
        authStorage._pendingOwner = address(0);

        emit AUTH_OwnershipTransferred(oldOwner, authStorage._owner);
    }

    function pendingOwner() public view virtual returns (address) {
        return authStorage._pendingOwner;
    }
}