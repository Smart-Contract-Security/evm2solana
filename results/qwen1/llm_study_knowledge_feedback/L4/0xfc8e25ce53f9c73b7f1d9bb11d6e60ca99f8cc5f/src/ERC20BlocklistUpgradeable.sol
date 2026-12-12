contract ERC20BlocklistUpgradeable {
    mapping(address => bool) private _blocked;

    event UserBlocked(address user);
    event UserUnblocked(address user);

    function blocked(address account) public view virtual returns (bool) {
        return _blocked[account];
    }

    function _blockUser(address user) internal virtual returns (bool) {
        bool isBlocked = blocked(user);
        if (!isBlocked) {
            _blocked[user] = true;
            emit UserBlocked(user);
        }
        return isBlocked;
    }

    function _unblockUser(address user) internal virtual returns (bool) {
        bool isBlocked = blocked(user);
        if (isBlocked) {
            _blocked[user] = false;
            emit UserUnblocked(user);
        }
        return isBlocked;
    }

    function _update(address from, address to, uint64 value) internal virtual {
        require(!blocked(from));
        require(!blocked(to));
    }

    function _approve(address owner, address spender, uint64 value, bool emitEvent) internal virtual {
        require(!blocked(owner));
    }
}