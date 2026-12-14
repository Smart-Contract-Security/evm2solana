// SPDX-License-Identifier: AGPL-3.0-only
pragma solidity >=0.8.0;

import {Initializable} from "@openzeppelin/contracts-upgradeable/proxy/utils/Initializable.sol";
import {ContextUpgradeable} from "@openzeppelin/contracts-upgradeable/utils/ContextUpgradeable.sol";
import {Authority} from "@solmate/auth/Auth.sol";

abstract contract AuthUpgradeable is Initializable, ContextUpgradeable {
    event AUTH_OwnershipTransferred(address indexed previousOwner, address indexed newOwner);
    event AUTH_AuthorityUpdated(address indexed user, Authority indexed newAuthority);
    event AUTH_OwnershipTransferStarted(address indexed previousOwner, address indexed newOwner);

    error AUTH_UNAUTHORIZED();
    error AUTH_ZERO_ADDRESS();

    struct AuthStorage {
        address _owner;
        Authority _authority;
        address _pendingOwner;
    }

    bytes32 private constant AuthStorageLocation = 0x341f7c713c76cb881fd7047f7cccebe3fe10eddfc5e20fe83ee7e0b505e8ea00;

    function _getAuthStorage() private pure returns (AuthStorage storage $) {
        assembly {
            $.slot := AuthStorageLocation
        }
    }

    function __Auth_init(address _owner, Authority _authority) internal onlyInitializing {
        __Auth_init_unchained(_owner, _authority);
    }

    function __Auth_init_unchained(address _owner, Authority _authority) internal onlyInitializing {
        AuthStorage storage $ = _getAuthStorage();
        $._owner = _owner;
        emit AUTH_OwnershipTransferred(address(0), _owner);
        $._authority = _authority;
        emit AUTH_AuthorityUpdated(_msgSender(), _authority);
    }

    modifier requiresAuth() virtual {
        _checkAuth();
        _;
    }

    function _checkAuth() internal view virtual {
        if (!isAuthorized(_msgSender(), msg.sig)) {
            revert AUTH_UNAUTHORIZED();
        }
    }

    function owner() public view virtual returns (address) {
        AuthStorage storage $ = _getAuthStorage();
        return $._owner;
    }

    function authority() public view virtual returns (Authority) {
        AuthStorage storage $ = _getAuthStorage();
        return $._authority;
    }

    function isAuthorized(address user, bytes4 functionSig) internal view virtual returns (bool) {
        Authority auth = authority();
        return (address(auth) != address(0) && auth.canCall(user, address(this), functionSig)) || user == owner();
    }

    function setAuthority(Authority newAuthority) public virtual {
        AuthStorage storage $ = _getAuthStorage();
        require(_msgSender() == owner() || $._authority.canCall(_msgSender(), address(this), msg.sig));
        $._authority = newAuthority;
        emit AUTH_AuthorityUpdated(_msgSender(), newAuthority);
    }

    function transferOwnership(address newOwner) public virtual requiresAuth {
        if (newOwner == address(0)) revert AUTH_ZERO_ADDRESS();
        AuthStorage storage $ = _getAuthStorage();
        $._pendingOwner = newOwner;
        emit AUTH_OwnershipTransferStarted(_msgSender(), newOwner);
    }

    function acceptOwnership() public virtual {
        AuthStorage storage $ = _getAuthStorage();
        if (_msgSender() != $._pendingOwner) revert AUTH_UNAUTHORIZED();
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