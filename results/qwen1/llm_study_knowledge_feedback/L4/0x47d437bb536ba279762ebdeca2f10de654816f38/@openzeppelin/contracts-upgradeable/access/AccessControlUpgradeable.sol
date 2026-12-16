contract AccessControlUpgradeable {
    struct RoleData {
        mapping(address => bool) hasRole;
        bytes32 adminRole;
    }

    bytes32 public constant DEFAULT_ADMIN_ROLE = 0x00;

    struct AccessControlStorage {
        mapping(bytes32 => RoleData) _roles;
    }

    AccessControlStorage private _accessControlStorage;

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
        return _accessControlStorage._roles[role].hasRole[account];
    }

    function _checkRole(bytes32 role, address signer) internal view virtual {
        _checkRole(role, signer, signer);
    }

    function _checkRole(bytes32 role, address account, address signer) internal view virtual {
        require(hasRole(role, account));
    }

    function getRoleAdmin(bytes32 role) public view virtual returns (bytes32) {
        return _accessControlStorage._roles[role].adminRole;
    }

    /// @param signer The signer account
    function grantRole(bytes32 role, address account, address signer) public virtual onlyRole(getRoleAdmin(role), signer) {
        _grantRole(role, account, signer);
    }

    /// @param signer The signer account
    function revokeRole(bytes32 role, address account, address signer) public virtual onlyRole(getRoleAdmin(role), signer) {
        _revokeRole(role, account, signer);
    }

    /// @param callerConfirmation The caller confirmation account
    /// @account callerConfirmation
    function renounceRole(bytes32 role, address callerConfirmation) public virtual {
        require(callerConfirmation == tx.accounts.callerConfirmation.key);
        _revokeRole(role, callerConfirmation, callerConfirmation);
    }

    function _setRoleAdmin(bytes32 role, bytes32 adminRole) internal virtual {
        bytes32 previousAdminRole = getRoleAdmin(role);
        _accessControlStorage._roles[role].adminRole = adminRole;
        emit RoleAdminChanged(role, previousAdminRole, adminRole);
    }

    function _grantRole(bytes32 role, address account, address signer) internal virtual returns (bool) {
        if (!hasRole(role, account)) {
            _accessControlStorage._roles[role].hasRole[account] = true;
            emit RoleGranted(role, account, signer);
            return true;
        } else {
            return false;
        }
    }

    function _revokeRole(bytes32 role, address account, address signer) internal virtual returns (bool) {
        if (hasRole(role, account)) {
            _accessControlStorage._roles[role].hasRole[account] = false;
            emit RoleRevoked(role, account, signer);
            return true;
        } else {
            return false;
        }
    }
}