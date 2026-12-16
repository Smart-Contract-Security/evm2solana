// SPDX-License-Identifier: MIT
import "solana";

interface IAccessControl {
    function grantRole(bytes32 role, address account) external;
    function revokeRole(bytes32 role, address account) external;
    function renounceRole(bytes32 role, address account) external;
    function hasRole(bytes32 role, address account) external view returns (bool);
    function getRoleAdmin(bytes32 role) external view returns (bytes32);
    function supportsInterface(bytes4 interfaceId) external view returns (bool);
}

interface IAccessControlDefaultAdminRules is IAccessControl {
    event DefaultAdminTransferScheduled(address newAdmin, uint64 acceptSchedule);
    event DefaultAdminTransferCanceled();
    event DefaultAdminDelayChangeScheduled(uint64 newDelay, uint64 effectSchedule);
    event DefaultAdminDelayChangeCanceled();

    function defaultAdmin() external view returns (address);
    function pendingDefaultAdmin() external view returns (address newAdmin, uint64 schedule);
    function defaultAdminDelay() external view returns (uint64);
    function pendingDefaultAdminDelay() external view returns (uint64 newDelay, uint64 schedule);
    function defaultAdminDelayIncreaseWait() external view returns (uint64);
    function beginDefaultAdminTransfer(address newAdmin) external;
    function cancelDefaultAdminTransfer() external;
    function acceptDefaultAdminTransfer() external;
    function changeDefaultAdminDelay(uint64 newDelay) external;
    function rollbackDefaultAdminDelay() external;
}

interface IERC5313 {
    function owner() external view returns (address);
}

library SafeCast {
    function toUint64(uint256 value) internal pure returns (uint64) {
        require(value <= type(uint64).max, "SafeCast: value doesn't fit in 64 bits");
        return uint64(value);
    }
}

library Math {
    function min(uint64 a, uint64 b) internal pure returns (uint64) {
        return a < b ? a : b;
    }
}

abstract contract AccessControl is IAccessControl {
    bytes32 public constant DEFAULT_ADMIN_ROLE = 0x00;

    mapping(bytes32 => mapping(address => bool)) private _roles;
    mapping(bytes32 => bytes32) private _roleAdmin;

    event RoleGranted(bytes32 role, address account, address sender);
    event RoleRevoked(bytes32 role, address account, address sender);
    event RoleAdminChanged(bytes32 role, bytes32 previousAdminRole, bytes32 newAdminRole);

    modifier onlyRole(bytes32 role) {
        require(hasRole(role, tx.accounts.signer.key), "AccessControl: unauthorized");
        _;
    }

    function supportsInterface(bytes4 interfaceId) public view virtual override returns (bool) {
        return interfaceId == type(IAccessControl).interfaceId;
    }

    function hasRole(bytes32 role, address account) public view virtual override returns (bool) {
        return _roles[role][account];
    }

    function getRoleAdmin(bytes32 role) public view virtual override returns (bytes32) {
        return _roleAdmin[role];
    }

    function grantRole(bytes32 role, address account) public virtual override onlyRole(getRoleAdmin(role)) {
        _grantRole(role, account);
    }

    function revokeRole(bytes32 role, address account) public virtual override onlyRole(getRoleAdmin(role)) {
        _revokeRole(role, account);
    }

    function renounceRole(bytes32 role, address account) public virtual override {
        require(account == tx.accounts.signer.key, "AccessControl: can only renounce roles for self");
        _revokeRole(role, account);
    }

    function _grantRole(bytes32 role, address account) internal virtual {
        if (!hasRole(role, account)) {
            _roles[role][account] = true;
            emit RoleGranted(role, account, tx.accounts.signer.key);
        }
    }

    function _revokeRole(bytes32 role, address account) internal virtual {
        if (hasRole(role, account)) {
            _roles[role][account] = false;
            emit RoleRevoked(role, account, tx.accounts.signer.key);
        }
    }

    function _setRoleAdmin(bytes32 role, bytes32 adminRole) internal virtual {
        bytes32 previousAdminRole = getRoleAdmin(role);
        _roleAdmin[role] = adminRole;
        emit RoleAdminChanged(role, previousAdminRole, adminRole);
    }
}

@program_id("AcCeSsCoNtRoLdEfAuLtAdMiNrUlEs1111111111111111")
abstract contract AccessControlDefaultAdminRules is IAccessControlDefaultAdminRules, IERC5313, AccessControl {
    @mutableSigner
    AccountInfo signer;

    @mutableAccount
    AccountInfo dataAccount;

    address private _pendingDefaultAdmin;
    uint64 private _pendingDefaultAdminSchedule;

    uint64 private _currentDelay;
    address private _currentDefaultAdmin;

    uint64 private _pendingDelay;
    uint64 private _pendingDelaySchedule;

    @payer(signer)
    constructor(@seed bytes seed, uint64 initialDelay, address initialDefaultAdmin) {
        require(initialDefaultAdmin != address(0), "AccessControl: 0 default admin");
        _currentDelay = initialDelay;
        _grantRole(DEFAULT_ADMIN_ROLE, initialDefaultAdmin);
    }

    function supportsInterface(bytes4 interfaceId) public view virtual override(AccessControl, IAccessControl) returns (bool) {
        return interfaceId == type(IAccessControlDefaultAdminRules).interfaceId || super.supportsInterface(interfaceId);
    }

    function owner() public view virtual override returns (address) {
        return defaultAdmin();
    }

    function grantRole(bytes32 role, address account) public virtual override(AccessControl, IAccessControl) {
        require(role != DEFAULT_ADMIN_ROLE, "AccessControl: cant directly grant default admin role");
        super.grantRole(role, account);
    }

    function revokeRole(bytes32 role, address account) public virtual override(AccessControl, IAccessControl) {
        require(role != DEFAULT_ADMIN_ROLE, "AccessControl: cant directly revoke default admin role");
        super.revokeRole(role, account);
    }

    function renounceRole(bytes32 role, address account) public virtual override(AccessControl, IAccessControl) {
        if (role == DEFAULT_ADMIN_ROLE && account == defaultAdmin()) {
            (address newDefaultAdmin, uint64 schedule) = pendingDefaultAdmin();
            require(
                newDefaultAdmin == address(0) && _isScheduleSet(schedule) && _hasSchedulePassed(schedule),
                "AccessControl: only can renounce in two delayed steps"
            );
            delete _pendingDefaultAdminSchedule;
        }
        super.renounceRole(role, account);
    }

    function _grantRole(bytes32 role, address account) internal virtual override {
        if (role == DEFAULT_ADMIN_ROLE) {
            require(defaultAdmin() == address(0), "AccessControl: default admin already granted");
            _currentDefaultAdmin = account;
        }
        super._grantRole(role, account);
    }

    function _revokeRole(bytes32 role, address account) internal virtual override {
        if (role == DEFAULT_ADMIN_ROLE && account == defaultAdmin()) {
            delete _currentDefaultAdmin;
        }
        super._revokeRole(role, account);
    }

    function _setRoleAdmin(bytes32 role, bytes32 adminRole) internal virtual override {
        require(role != DEFAULT_ADMIN_ROLE, "AccessControl: cant violate default admin rules");
        super._setRoleAdmin(role, adminRole);
    }

    function defaultAdmin() public view virtual override returns (address) {
        return _currentDefaultAdmin;
    }

    function pendingDefaultAdmin() public view virtual override returns (address newAdmin, uint64 schedule) {
        return (_pendingDefaultAdmin, _pendingDefaultAdminSchedule);
    }

    function defaultAdminDelay() public view virtual override returns (uint64) {
        uint64 schedule = _pendingDelaySchedule;
        return (_isScheduleSet(schedule) && _hasSchedulePassed(schedule)) ? _pendingDelay : _currentDelay;
    }

    function pendingDefaultAdminDelay() public view virtual override returns (uint64 newDelay, uint64 schedule) {
        schedule = _pendingDelaySchedule;
        return (_isScheduleSet(schedule) && !_hasSchedulePassed(schedule)) ? (_pendingDelay, schedule) : (0, 0);
    }

    function defaultAdminDelayIncreaseWait() public view virtual override returns (uint64) {
        return 5 days;
    }

    function beginDefaultAdminTransfer(address newAdmin) public virtual override onlyRole(DEFAULT_ADMIN_ROLE) {
        _beginDefaultAdminTransfer(newAdmin);
    }

    function _beginDefaultAdminTransfer(address newAdmin) internal virtual {
        uint64 newSchedule = SafeCast.toUint64(block.timestamp) + defaultAdminDelay();
        _setPendingDefaultAdmin(newAdmin, newSchedule);
        emit DefaultAdminTransferScheduled(newAdmin, newSchedule);
    }

    function cancelDefaultAdminTransfer() public virtual override onlyRole(DEFAULT_ADMIN_ROLE) {
        _cancelDefaultAdminTransfer();
    }

    function _cancelDefaultAdminTransfer() internal virtual {
        _setPendingDefaultAdmin(address(0), 0);
    }

    function acceptDefaultAdminTransfer() public virtual override {
        (address newDefaultAdmin, ) = pendingDefaultAdmin();
        require(tx.accounts.signer.key == newDefaultAdmin, "AccessControl: pending admin must accept");
        _acceptDefaultAdminTransfer();
    }

    function _acceptDefaultAdminTransfer() internal virtual {
        (address newAdmin, uint64 schedule) = pendingDefaultAdmin();
        require(_isScheduleSet(schedule) && _hasSchedulePassed(schedule), "AccessControl: transfer delay not passed");
        _revokeRole(DEFAULT_ADMIN_ROLE, defaultAdmin());
        _grantRole(DEFAULT_ADMIN_ROLE, newAdmin);
        delete _pendingDefaultAdmin;
        delete _pendingDefaultAdminSchedule;
    }

    function changeDefaultAdminDelay(uint64 newDelay) public virtual override onlyRole(DEFAULT_ADMIN_ROLE) {
        _changeDefaultAdminDelay(newDelay);
    }

    function _changeDefaultAdminDelay(uint64 newDelay) internal virtual {
        uint64 newSchedule = SafeCast.toUint64(block.timestamp) + _delayChangeWait(newDelay);
        _setPendingDelay(newDelay, newSchedule);
        emit DefaultAdminDelayChangeScheduled(newDelay, newSchedule);
    }

    function rollbackDefaultAdminDelay() public virtual override onlyRole(DEFAULT_ADMIN_ROLE) {
        _rollbackDefaultAdminDelay();
    }

    function _rollbackDefaultAdminDelay() internal virtual {
        _setPendingDelay(0, 0);
    }

    function _delayChangeWait(uint64 newDelay) internal view virtual returns (uint64) {
        uint64 currentDelay = defaultAdminDelay();
        return
            newDelay > currentDelay
                ? uint64(Math.min(newDelay, defaultAdminDelayIncreaseWait()))
                : currentDelay - newDelay;
    }

    function _setPendingDefaultAdmin(address newAdmin, uint64 newSchedule) private {
        (, uint64 oldSchedule) = pendingDefaultAdmin();

        _pendingDefaultAdmin = newAdmin;
        _pendingDefaultAdminSchedule = newSchedule;

        if (_isScheduleSet(oldSchedule)) {
            emit DefaultAdminTransferCanceled();
        }
    }

    function _setPendingDelay(uint64 newDelay, uint64 newSchedule) private {
        uint64 oldSchedule = _pendingDelaySchedule;

        if (_isScheduleSet(oldSchedule)) {
            if (_hasSchedulePassed(oldSchedule)) {
                _currentDelay = _pendingDelay;
            } else {
                emit DefaultAdminDelayChangeCanceled();
            }
        }

        _pendingDelay = newDelay;
        _pendingDelaySchedule = newSchedule;
    }

    function _isScheduleSet(uint64 schedule) private pure returns (bool) {
        return schedule != 0;
    }

    function _hasSchedulePassed(uint64 schedule) private view returns (bool) {
        return schedule < block.timestamp;
    }
}