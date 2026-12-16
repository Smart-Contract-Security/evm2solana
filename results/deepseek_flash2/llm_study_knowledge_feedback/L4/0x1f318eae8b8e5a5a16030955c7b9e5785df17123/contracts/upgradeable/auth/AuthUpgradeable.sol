// SPDX-License-Identifier: AGPL-3.0-only

abstract contract AuthUpgradeable {
    event AUTH_OwnershipTransferred(address indexed previousOwner, address indexed newOwner);
    event AUTH_AuthorityUpdated(address indexed user, address indexed newAuthority);
    event AUTH_OwnershipTransferStarted(address indexed previousOwner, address indexed newOwner);

    struct AuthStorage {
        address _owner;
        address _authority;
        address _pendingOwner;
    }

    bytes32 private constant AuthStorageLocation = 0x341f7c713c76cb881fd7047f7cccebe3fe10eddfc5e20fe83ee7e0b505e8ea00;

    function _getAuthStorage() private pure returns (AuthStorage storage $) {
        assembly {
            $.slot := AuthStorageLocation
        }
    }

    function __Auth_init(address _owner, address _authority) internal {
        __Auth_init_unchained(_owner, _authority);
    }

    function __Auth_init_unchained(address _owner, address _authority) internal {
        AuthStorage storage $ = _getAuthStorage();
        $._owner = _owner;
        emit AUTH_OwnershipTransferred(address(0), _owner);
        $._authority = _authority;
        emit AUTH_AuthorityUpdated(tx.accounts.dataAccount.key, _authority);
    }

    modifier requiresAuth() virtual {
        _checkAuth();
        _;
    }

    function _checkAuth() internal view virtual {
        if (!isAuthorized(tx.accounts.dataAccount.key, msg.sig)) {
            revert("AUTH_UNAUTHORIZED");
        }
    }

    function owner() public view virtual returns (address) {
        AuthStorage storage $ = _getAuthStorage();
        return $._owner;
    }

    function authority() public view virtual returns (address) {
        AuthStorage storage $ = _getAuthStorage();
        return $._authority;
    }

    function isAuthorized(address user, bytes8 functionSig) internal view virtual returns (bool) {
        address auth = authority();

        return (auth != address(0) && _canCall(auth, user, address(this), functionSig)) || user == owner();
    }

    function _canCall(address auth, address user, address target, bytes8 functionSig) internal view virtual returns (bool) {
        // On Solana, external calls to arbitrary programs require explicit account setup.
        // Since this is an abstract contract, the actual authorization logic must be
        // implemented by the derived contract. This default implementation returns false.
        return false;
    }

    function setAuthority(address newAuthority) public virtual {
        AuthStorage storage $ = _getAuthStorage();
        require(tx.accounts.dataAccount.key == owner() || _canCall($._authority, tx.accounts.dataAccount.key, address(this), msg.sig));

        $._authority = newAuthority;

        emit AUTH_AuthorityUpdated(tx.accounts.dataAccount.key, newAuthority);
    }

    function transferOwnership(address newOwner) public virtual requiresAuth {
        if (newOwner == address(0)) revert("AUTH_ZERO_ADDRESS");

        AuthStorage storage $ = _getAuthStorage();
        $._pendingOwner = newOwner;

        emit AUTH_OwnershipTransferStarted(tx.accounts.dataAccount.key, newOwner);
    }

    function acceptOwnership() public virtual {
        AuthStorage storage $ = _getAuthStorage();

        if (tx.accounts.dataAccount.key != $._pendingOwner) revert("AUTH_UNAUTHORIZED");

        address oldOwner = $._owner;
        $._owner = $._pendingOwner;
        $._pendingOwner = address(0);

        emit AUTH_OwnershipTransferred(oldOwner, $._owner);
    }

    function pendingOwner() public view virtual returns (address) {
        AuthStorage storage $ = _getAuthStorage();
        return $._pendingOwner;
    }
}