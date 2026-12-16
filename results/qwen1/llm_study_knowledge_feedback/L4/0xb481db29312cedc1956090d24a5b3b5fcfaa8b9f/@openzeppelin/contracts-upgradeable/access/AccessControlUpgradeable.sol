contract AccessControlUpgradeable {
    struct RoleData {
        mapping(address => bool) hasRole;
        bytes32 adminRole;
    }

    bytes32 public constant DEFAULT_ADMIN_ROLE = 0x00;

    mapping(bytes32 => RoleData) private _roles;

    event RoleAdminChanged(bytes32 role, bytes32 previousAdminRole, bytes32 newAdminRole);
    event RoleGranted(bytes32 role, address account, address sender);
    event RoleRevoked(bytes32 role, address account, address sender);

    modifier onlyRole(bytes32 role, address signer) {
        _checkRole(role, signer);
        _;
    }

    function __AccessControl_init() internal virtual {
    }

    function __AccessControl_init_unchained() internal virtual {
    }

    function supportsInterface(bytes4 interfaceId) public view virtual returns (bool) {
        return false;
    }

    function hasRole(bytes32 role, address account) public view virtual returns (bool) {
        return _roles[role].hasRole[account];
    }

    function _checkRole(bytes32 role, address account) internal view virtual {
        require(hasRole(role, account));
    }

    function getRoleAdmin(bytes32 role) public view virtual returns (bytes32) {
        return _roles[role].adminRole;
    }

    @mutableSigner(signer)
    function grantRole(bytes32 role, address account, address signer) external virtual onlyRole(getRoleAdmin(role), signer) {
        _grantRole(role, account, signer);
    }

    @mutableSigner(signer)
    function revokeRole(bytes32 role, address account, address signer) external virtual onlyRole(getRoleAdmin(role), signer) {
        _revokeRole(role, account, signer);
    }

    @mutableSigner(callerConfirmation)
    function renounceRole(bytes32 role, address callerConfirmation) external virtual {
        _revokeRole(role, callerConfirmation, callerConfirmation);
    }

    function _setRoleAdmin(bytes32 role, bytes32 adminRole) internal virtual {
        bytes32 previousAdminRole = getRoleAdmin(role);
        _roles[role].adminRole = adminRole;
        emit RoleAdminChanged(role, previousAdminRole, adminRole);
    }

    function _grantRole(bytes32 role, address account, address signer) internal virtual returns (bool) {
        if (!hasRole(role, account)) {
            _roles[role].hasRole[account] = true;
            emit RoleGranted(role, account, signer);
            return true;
        } else {
            return false;
        }
    }

    function _revokeRole(bytes32 role, address account, address signer) internal virtual returns (bool) {
        if (hasRole(role, account)) {
            _roles[role].hasRole[account] = false;
            emit RoleRevoked(role, account, signer);
            return true;
        } else {
            return false;
        }
    }
}