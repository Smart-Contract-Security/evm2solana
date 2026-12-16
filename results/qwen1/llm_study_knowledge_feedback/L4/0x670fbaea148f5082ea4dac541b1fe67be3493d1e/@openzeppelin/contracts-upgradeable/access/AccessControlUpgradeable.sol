import 'solana';

@program_id("AccessControlUpgradeable11111111111111111111111")
abstract contract AccessControlUpgradeable {
    struct RoleData {
        mapping(address => bool) hasRole;
        bytes32 adminRole;
    }

    bytes32 public constant DEFAULT_ADMIN_ROLE = 0x00;

    mapping(bytes32 => RoleData) internal _roles;

    event RoleAdminChanged(bytes32 role, bytes32 previousAdminRole, bytes32 newAdminRole);
    event RoleGranted(bytes32 role, address account, address sender);
    event RoleRevoked(bytes32 role, address account, address sender);

    modifier onlyRole(bytes32 role, address caller) {
        _checkRole(role, caller);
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

    function _checkRole(bytes32 role) internal view virtual {
        _checkRole(role, tx.accounts.feePayer.key);
    }

    function _checkRole(bytes32 role, address account) internal view virtual {
        require(hasRole(role, account));
    }

    function getRoleAdmin(bytes32 role) public view virtual returns (bytes32) {
        return _roles[role].adminRole;
    }

    @mutableSigner(feePayer)
    function grantRole(bytes32 role, address account) public virtual onlyRole(getRoleAdmin(role), tx.accounts.feePayer.key) {
        _grantRole(role, account);
    }

    @mutableSigner(feePayer)
    function revokeRole(bytes32 role, address account) public virtual onlyRole(getRoleAdmin(role), tx.accounts.feePayer.key) {
        _revokeRole(role, account);
    }

    @mutableSigner(feePayer)
    function renounceRole(bytes32 role, address callerConfirmation) public virtual {
        require(callerConfirmation == tx.accounts.feePayer.key);
        _revokeRole(role, callerConfirmation);
    }

    function _setRoleAdmin(bytes32 role, bytes32 adminRole) internal virtual {
        bytes32 previousAdminRole = getRoleAdmin(role);
        _roles[role].adminRole = adminRole;
        emit RoleAdminChanged(role, previousAdminRole, adminRole);
    }

    function _grantRole(bytes32 role, address account) internal virtual returns (bool) {
        if (!hasRole(role, account)) {
            _roles[role].hasRole[account] = true;
            emit RoleGranted(role, account, tx.accounts.feePayer.key);
            return true;
        } else {
            return false;
        }
    }

    function _revokeRole(bytes32 role, address account) internal virtual returns (bool) {
        if (hasRole(role, account)) {
            _roles[role].hasRole[account] = false;
            emit RoleRevoked(role, account, tx.accounts.feePayer.key);
            return true;
        } else {
            return false;
        }
    }
}