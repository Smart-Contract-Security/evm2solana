// SPDX-License-Identifier: MIT

import {AccountInfo} from "solana";

library EnumerableSet {
    struct AddressSet {
        address[] _values;
        mapping(address => uint64) _indexes;
    }

    function add(AddressSet storage set, address value) internal returns (bool) {
        if (!contains(set, value)) {
            set._values.push(value);
            set._indexes[value] = uint64(set._values.length);
            return true;
        }
        return false;
    }

    function remove(AddressSet storage set, address value) internal returns (bool) {
        if (contains(set, value)) {
            uint64 valueIndex = set._indexes[value];
            uint64 lastIndex = uint64(set._values.length) - 1;
            if (valueIndex != lastIndex) {
                address lastValue = set._values[lastIndex];
                set._values[valueIndex] = lastValue;
                set._indexes[lastValue] = valueIndex;
            }
            set._values.pop();
            delete set._indexes[value];
            return true;
        }
        return false;
    }

    function contains(AddressSet storage set, address value) internal view returns (bool) {
        return set._indexes[value] > 0;
    }

    function length(AddressSet storage set) internal view returns (uint64) {
        return uint64(set._values.length);
    }

    function at(AddressSet storage set, uint64 index) internal view returns (address) {
        return set._values[index];
    }
}

@program_id("AccessControl11111111111111111111111111111111")
abstract contract AccessControl {
    using EnumerableSet for EnumerableSet.AddressSet;

    struct RoleData {
        EnumerableSet.AddressSet members;
        bytes32 adminRole;
    }

    mapping(bytes32 => RoleData) private _roles;

    bytes32 public constant DEFAULT_ADMIN_ROLE = 0x00;

    event RoleAdminChanged(bytes32 role, bytes32 previousAdminRole, bytes32 newAdminRole);
    event RoleGranted(bytes32 role, address account, address sender);
    event RoleRevoked(bytes32 role, address account, address sender);

    @account(sender)
    function hasRole(bytes32 role, address account) public view returns (bool) {
        return _roles[role].members.contains(account);
    }

    @account(sender)
    function getRoleMemberCount(bytes32 role) public view returns (uint64) {
        return _roles[role].members.length();
    }

    @account(sender)
    function getRoleMember(bytes32 role, uint64 index) public view returns (address) {
        return _roles[role].members.at(index);
    }

    @account(sender)
    function getRoleAdmin(bytes32 role) public view returns (bytes32) {
        return _roles[role].adminRole;
    }

    @mutableSigner(sender)
    function grantRole(bytes32 role, address account) external virtual {
        require(hasRole(_roles[role].adminRole, tx.accounts.sender.key));
        _grantRole(role, account);
    }

    @mutableSigner(sender)
    function revokeRole(bytes32 role, address account) external virtual {
        require(hasRole(_roles[role].adminRole, tx.accounts.sender.key));
        _revokeRole(role, account);
    }

    @mutableSigner(sender)
    function renounceRole(bytes32 role, address account) external virtual {
        require(account == tx.accounts.sender.key);
        _revokeRole(role, account);
    }

    function _setupRole(bytes32 role, address account) internal virtual {
        _grantRole(role, account);
    }

    function _setRoleAdmin(bytes32 role, bytes32 adminRole) internal virtual {
        emit RoleAdminChanged(role, _roles[role].adminRole, adminRole);
        _roles[role].adminRole = adminRole;
    }

    function _grantRole(bytes32 role, address account) private {
        if (_roles[role].members.add(account)) {
            emit RoleGranted(role, account, tx.accounts.sender.key);
        }
    }

    function _revokeRole(bytes32 role, address account) private {
        if (_roles[role].members.remove(account)) {
            emit RoleRevoked(role, account, tx.accounts.sender.key);
        }
    }
}