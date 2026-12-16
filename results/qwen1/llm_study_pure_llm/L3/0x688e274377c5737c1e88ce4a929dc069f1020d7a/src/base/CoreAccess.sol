// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

interface IVaultAuthority {
    function hasRole(bytes32 role, address account) external view returns (bool);
}

library Roles {
    bytes32 constant DEFAULT_ADMIN_ROLE = 0x00;
    bytes32 constant SUPER_ADMIN_ROLE = keccak256("SUPER_ADMIN_ROLE");
}

abstract contract UUPSUpgradeable {
    function _authorizeUpgrade(address newImplementation) internal virtual;
}

/// @title CoreAccess
@program_id("CoreAccess111111111111111111111111111111111111")
abstract contract CoreAccess is UUPSUpgradeable {
    IVaultAuthority public authority;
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
        authority = IVaultAuthority(authority_);
        emit AuthoritySet(authority_);
    }

    modifier onlyAdmin() {
        _checkRole(Roles.DEFAULT_ADMIN_ROLE, msg.sender);
        _;
    }

    modifier onlySuperAdmin() {
        _checkRole(Roles.SUPER_ADMIN_ROLE, msg.sender);
        _;
    }

    modifier onlyRole(bytes32 role) {
        _checkRole(role, msg.sender);
        _;
    }

    function _authorizeUpgrade(address) internal override onlySuperAdmin { }

    function hasRole(bytes32 role, address account) public view returns (bool) {
        return address(authority) != address(0) && authority.hasRole(role, account);
    }

    function _checkRole(bytes32 role, address account) internal view {
        require(hasRole(role, account), "CoreAccess: missing role");
    }
}