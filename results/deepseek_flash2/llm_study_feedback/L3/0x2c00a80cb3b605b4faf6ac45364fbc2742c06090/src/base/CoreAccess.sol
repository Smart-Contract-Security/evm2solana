// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import { Roles } from "../libraries/Roles.sol";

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

    function hasRole(bytes32 role, address account) public view returns (bool) {
        return authority != address(0) && _hasRole(authority, role, account);
    }

    function _hasRole(address authority_, bytes32 role, address account) internal view returns (bool) {
        // Inline the IVaultAuthority interface call to avoid external dependency
        // This assumes the authority contract has a hasRole(bytes32,address) function
        (bool success, bytes memory data) = authority_.call(
            abi.encodeWithSignature("hasRole(bytes32,address)", role, account)
        );
        return success && data.length >= 32 && abi.decode(data, (bool));
    }

    function _checkRole(bytes32 role, address account) internal view {
        require(hasRole(role, account), "CoreAccess: missing role");
    }
}