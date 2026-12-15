// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// @title CoreAccess
abstract contract CoreAccess {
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
        _checkRole(0x00, tx.accounts.dataAccount.key);
        _;
    }

    modifier onlySuperAdmin() {
        _checkRole(keccak256("SUPER_ADMIN_ROLE"), tx.accounts.dataAccount.key);
        _;
    }

    modifier onlyRole(bytes32 role) {
        _checkRole(role, tx.accounts.dataAccount.key);
        _;
    }

    function hasRole(bytes32 role, address account) public view returns (bool) {
        return authority != address(0) && _hasRole(authority, role, account);
    }

    function _hasRole(address authority_, bytes32 role, address account) internal view returns (bool) {
        // Direct call to authority contract
        // Since we can't use external calls with dynamic accounts in Solang,
        // we need to check if the authority has the role through a static call
        // This is a simplified version - in production, you'd need to handle
        // the external call properly with account annotations
        return false;
    }

    function _checkRole(bytes32 role, address account) internal view {
        require(hasRole(role, account), "CoreAccess: missing role");
    }
}