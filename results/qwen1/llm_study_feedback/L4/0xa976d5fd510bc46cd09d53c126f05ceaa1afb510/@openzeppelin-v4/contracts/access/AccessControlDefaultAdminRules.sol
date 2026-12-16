// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

interface IAccessControl {
    event RoleAdminChanged(bytes32 indexed role, bytes32 indexed previousAdminRole, bytes32 indexed newAdminRole);
    event RoleGranted(bytes32 indexed role, address indexed account, address indexed sender);
    event RoleRevoked(bytes32 indexed role, address indexed account, address indexed sender);
    function hasRole(bytes32 role, address account) external view returns (bool);
    function getRoleAdmin(bytes32 role) external view returns (bytes32);
    function grantRole(bytes32 role, address account) external;
    function revokeRole(bytes32 role, address account) external;
    function renounceRole(bytes32 role, address account) external;
}

interface IERC5313 {
    function owner() external view returns (address);
}

abstract contract AccessControl is IAccessControl {
    bytes32 public constant DEFAULT_ADMIN_ROLE = 0x00;
    mapping(bytes32 => mapping(address => bool)) private _roles;
    mapping(bytes32 => bytes32) private _roleAdmins;

    modifier onlyRole(bytes32 role, address caller) {
        require(hasRole(role, caller));
        _;
    }

    function supportsInterface(bytes4 interfaceId) public view virtual returns (bool) {
        return interfaceId == bytes4(type(IAccessControl).interfaceId);
    }

    function hasRole(bytes32 role, address account) public view virtual override returns (bool) {
        return _roles[role][account];
    }

    function getRoleAdmin(bytes32 role) public view virtual override returns (bytes32) {
        return _roleAdmins[role];
    }

    function grantRole(bytes32 role, address account, address caller) public virtual override {
        require(hasRole(getRoleAdmin(role), caller));
        _grantRole(role, account, caller);
    }

    function revokeRole(bytes32 role, address account, address caller) public virtual override {
        require(hasRole(getRoleAdmin(role), caller));
        _revokeRole(role, account, caller);
    }

    function renounceRole(bytes32 role, address account, address caller) public virtual override {
        require(account == caller);
        _revokeRole(role, account, caller);
    }

    function _grantRole(bytes32 role, address account, address caller) internal virtual {
        if (!_roles[role][account]) {
            _roles[role][account] = true;
            emit RoleGranted(role, account, caller);
        }
    }

    function _revokeRole(bytes32 role, address account, address caller) internal virtual {
        if (_roles[role][account]) {
            _roles[role][account] = false;
            emit RoleRevoked(role, account, caller);
        }
    }

    function _setRoleAdmin(bytes32 role, bytes32 adminRole) internal virtual {
        bytes32 previousAdminRole = getRoleAdmin(role);
        _roleAdmins[role] = adminRole;
        emit RoleAdminChanged(role, previousAdminRole, adminRole);
    }
}

library SafeCast {
    function toUint48(uint256 value) internal pure returns (uint48) {
        require(value <= type(uint48).max);
        return uint48(value);
    }
}

interface IAccessControlDefaultAdminRules is IAccessControl {
    event DefaultAdminTransferScheduled(address indexed newAdmin, uint48 schedule);
    event DefaultAdminTransferCanceled();
    event DefaultAdminDelayChangeScheduled(uint48 newDelay, uint48 schedule);
    event DefaultAdminDelayChangeCanceled();

    function defaultAdmin() external view returns (address);
    function pendingDefaultAdmin() external view returns (address newAdmin, uint48 schedule);
    function defaultAdminDelay() external view returns (uint48);
    function pendingDefaultAdminDelay() external view returns (uint48 newDelay, uint48 schedule);
    function defaultAdminDelayIncreaseWait() external view returns (uint48);
    function beginDefaultAdminTransfer(address newAdmin, address caller) external;
    function cancelDefaultAdminTransfer(address caller) external;
    function acceptDefaultAdminTransfer(address caller) external;
    function changeDefaultAdminDelay(uint48 newDelay, address caller) external;
    function rollbackDefaultAdminDelay(address caller) external;
}

abstract contract AccessControlDefaultAdminRules is IAccessControlDefaultAdminRules, IERC5313, AccessControl {
    // pending admin pair read/written together frequently
    address private _pendingDefaultAdmin;
    uint48 private _pendingDefaultAdminSchedule; // 0 == unset

    uint48 private _currentDelay;
    address private _currentDefaultAdmin;

    // pending delay pair read/written together frequently
    uint48 private _pendingDelay;
    uint48 private _pendingDelaySchedule; // 0 == unset

    constructor(uint48 initialDelay, address initialDefaultAdmin) {
        require(initialDefaultAdmin != address(0));
        _currentDelay = initialDelay;
        _grantRole(DEFAULT_ADMIN_ROLE, initialDefaultAdmin, initialDefaultAdmin);
    }

    function supportsInterface(bytes4 interfaceId) public view virtual override returns (bool) {
        return interfaceId == bytes4(type(IAccessControlDefaultAdminRules).interfaceId) || super.supportsInterface(interfaceId);
    }

    function owner() public view virtual returns (address) {
        return defaultAdmin();
    }

    function grantRole(bytes32 role, address account, address caller) public virtual override(AccessControl, IAccessControl) {
        require(role != DEFAULT_ADMIN_ROLE);
        super.grantRole(role, account, caller);
    }

    function revokeRole(bytes32 role, address account, address caller) public virtual override(AccessControl, IAccessControl) {
        require(role != DEFAULT_ADMIN_ROLE);
        super.revokeRole(role, account, caller);
    }

    function renounceRole(bytes32 role, address account, address caller) public virtual override(AccessControl, IAccessControl) {
        if (role == DEFAULT_ADMIN_ROLE && account == defaultAdmin()) {
            (address newDefaultAdmin, uint48 schedule) = pendingDefaultAdmin();
            require(
                newDefaultAdmin == address(0) && _isScheduleSet(schedule) && _hasSchedulePassed(schedule)
            );
            delete _pendingDefaultAdminSchedule;
        }
        super.renounceRole(role, account, caller);
    }

    function _grantRole(bytes32 role, address account, address caller) internal virtual override {
        if (role == DEFAULT_ADMIN_ROLE) {
            require(defaultAdmin() == address(0));
            _currentDefaultAdmin = account;
        }
        super._grantRole(role, account, caller);
    }

    function _revokeRole(bytes32 role, address account, address caller) internal virtual override {
        if (role == DEFAULT_ADMIN_ROLE && account == defaultAdmin()) {
            delete _currentDefaultAdmin;
        }
        super._revokeRole(role, account, caller);
    }

    function _setRoleAdmin(bytes32 role, bytes32 adminRole) internal virtual override {
        require(role != DEFAULT_ADMIN_ROLE);
        super._setRoleAdmin(role, adminRole);
    }

    function defaultAdmin() public view virtual returns (address) {
        return _currentDefaultAdmin;
    }

    function pendingDefaultAdmin() public view virtual returns (address newAdmin, uint48 schedule) {
        return (_pendingDefaultAdmin, _pendingDefaultAdminSchedule);
    }

    function defaultAdminDelay() public view virtual returns (uint48) {
        uint48 schedule = _pendingDelaySchedule;
        return (_isScheduleSet(schedule) && _hasSchedulePassed(schedule)) ? _pendingDelay : _currentDelay;
    }

    function pendingDefaultAdminDelay() public view virtual returns (uint48 newDelay, uint48 schedule) {
        schedule = _pendingDelaySchedule;
        return (_isScheduleSet(schedule) && !_hasSchedulePassed(schedule)) ? (_pendingDelay, schedule) : (0, 0);
    }

    function defaultAdminDelayIncreaseWait() public view virtual returns (uint48) {
        return 5 days;
    }

    function beginDefaultAdminTransfer(address newAdmin, address caller) public virtual onlyRole(DEFAULT_ADMIN_ROLE, caller) {
        _beginDefaultAdminTransfer(newAdmin);
    }

    function _beginDefaultAdminTransfer(address newAdmin) internal virtual {
        uint48 newSchedule = SafeCast.toUint48(block.timestamp) + defaultAdminDelay();
        _setPendingDefaultAdmin(newAdmin, newSchedule);
        emit DefaultAdminTransferScheduled(newAdmin, newSchedule);
    }

    function cancelDefaultAdminTransfer(address caller) public virtual onlyRole(DEFAULT_ADMIN_ROLE, caller) {
        _cancelDefaultAdminTransfer();
    }

    function _cancelDefaultAdminTransfer() internal virtual {
        _setPendingDefaultAdmin(address(0), 0);
    }

    function acceptDefaultAdminTransfer(address caller) public virtual {
        (address newDefaultAdmin, ) = pendingDefaultAdmin();
        require(caller == newDefaultAdmin);
        _acceptDefaultAdminTransfer();
    }

    function _acceptDefaultAdminTransfer() internal virtual {
        (address newAdmin, uint48 schedule) = pendingDefaultAdmin();
        require(_isScheduleSet(schedule) && _hasSchedulePassed(schedule));
        _revokeRole(DEFAULT_ADMIN_ROLE, defaultAdmin(), newAdmin);
        _grantRole(DEFAULT_ADMIN_ROLE, newAdmin, newAdmin);
        delete _pendingDefaultAdmin;
        delete _pendingDefaultAdminSchedule;
    }

    function changeDefaultAdminDelay(uint48 newDelay, address caller) public virtual onlyRole(DEFAULT_ADMIN_ROLE, caller) {
        _changeDefaultAdminDelay(newDelay);
    }

    function _changeDefaultAdminDelay(uint48 newDelay) internal virtual {
        uint48 newSchedule = SafeCast.toUint48(block.timestamp) + _delayChangeWait(newDelay);
        _setPendingDelay(newDelay, newSchedule);
        emit DefaultAdminDelayChangeScheduled(newDelay, newSchedule);
    }

    function rollbackDefaultAdminDelay(address caller) public virtual onlyRole(DEFAULT_ADMIN_ROLE, caller) {
        _rollbackDefaultAdminDelay();
    }

    function _rollbackDefaultAdminDelay() internal virtual {
        _setPendingDelay(0, 0);
    }

    function _delayChangeWait(uint48 newDelay) internal view virtual returns (uint48) {
        uint48 currentDelay = defaultAdminDelay();

        uint48 waitIncrease = defaultAdminDelayIncreaseWait();
        return
            newDelay > currentDelay
                ? (newDelay < waitIncrease ? newDelay : waitIncrease)
                : currentDelay - newDelay;
    }

    function _setPendingDefaultAdmin(address newAdmin, uint48 newSchedule) private {
        (, uint48 oldSchedule) = pendingDefaultAdmin();

        _pendingDefaultAdmin = newAdmin;
        _pendingDefaultAdminSchedule = newSchedule;

        if (_isScheduleSet(oldSchedule)) {
            emit DefaultAdminTransferCanceled();
        }
    }

    function _setPendingDelay(uint48 newDelay, uint48 newSchedule) private {
        uint48 oldSchedule = _pendingDelaySchedule;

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

    function _isScheduleSet(uint48 schedule) private pure returns (bool) {
        return schedule != 0;
    }

    function _hasSchedulePassed(uint48 schedule) private view returns (bool) {
        return schedule < block.timestamp;
    }
}

@program_id("AccessContro111111111111111111111111111111111")
contract AccessControlProgram is AccessControlDefaultAdminRules {
    constructor(uint48 initialDelay, address initialDefaultAdmin) AccessControlDefaultAdminRules(initialDelay, initialDefaultAdmin) {}
}