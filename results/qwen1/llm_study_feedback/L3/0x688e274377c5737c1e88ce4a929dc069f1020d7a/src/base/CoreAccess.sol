// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

interface IVaultAuthority {
    function hasRole(bytes32 role, address account) external view returns (bool);
}

library Roles {
    bytes32 internal constant DEFAULT_ADMIN_ROLE = 0x00;
    bytes32 internal constant SUPER_ADMIN_ROLE = keccak256("SUPER_ADMIN_ROLE");
}

abstract contract UUPSUpgradeable {
    function _authorizeUpgrade(address newImplementation) internal virtual;
}

/// @title CoreAccess
@program_id("CoreAccess111111111111111111111111111111111")
abstract contract CoreAccess is UUPSUpgradeable {
    address public authority;
    bool private _coreAccessInitialized;

    event AuthoritySet(address indexed authority);

    constructor(address authority_) {
        if (authority_ == address(0)) {
            _coreAccessInitialized = true;
        } else {
            _initializeCoreAccess(authority_);
        }
    }

    function _initializeCoreAccess(address authority_) internal {
        require(!_coreAccessInitialized, "CoreAccess: initialized");
        require(authority_ != address(0), "CoreAccess: zero authority");
        _coreAccessInitialized = true;
        authority = authority_;
        emit AuthoritySet(authority_);
    }

    modifier onlyAdmin() {
        _checkRole(Roles.DEFAULT_ADMIN_ROLE, tx.accounts[0].key);
        _;
    }

    modifier onlySuperAdmin() {
        _checkRole(Roles.SUPER_ADMIN_ROLE, tx.accounts[0].key);
        _;
    }

    modifier onlyRole(bytes32 role) {
        _checkRole(role, tx.accounts[0].key);
        _;
    }

    function _authorizeUpgrade(address) internal override onlySuperAdmin { }

    function hasRole(bytes32 role, address account) public view returns (bool) {
        if (authority == address(0)) {
            return false;
        }
        IVaultAuthority auth = IVaultAuthority(authority);
        return auth.hasRole(role, account);
    }

    function _checkRole(bytes32 role, address account) internal view {
        require(hasRole(role, account), "CoreAccess: missing role");
    }
}