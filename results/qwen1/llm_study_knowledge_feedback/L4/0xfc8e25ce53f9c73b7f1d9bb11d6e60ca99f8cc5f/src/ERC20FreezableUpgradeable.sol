contract ERC20FreezableUpgradeable {
    mapping(address => uint64) private _balances;
    mapping(address => uint64) private _frozen;

    event TokensFrozen(address user, uint64 amount);
    event TokensUnfrozen(address user, uint64 amount);
    event Transfer(address from, address to, uint64 value);

    function frozen(address user) public view virtual returns (uint64) {
        return _frozen[user];
    }

    function freeze(address user, uint64 amount) external virtual {
        require(_isFreezer(tx.accounts[0].key), "not freezer");
        require(availableBalance(user) >= amount, "insufficient unfrozen balance");
        _frozen[user] = amount;
        emit TokensFrozen(user, amount);
    }

    function availableBalance(address account) public view returns (uint64 available) {
        available = balanceOf(account) - frozen(account);
    }

    function balanceOf(address account) public view returns (uint64) {
        return _balances[account];
    }

    function _isFreezer(address user) internal view virtual returns (bool);

    function _update(address from, address to, uint64 value) internal virtual {
        if (from != address(0)) {
            require(availableBalance(from) >= value, "insufficient unfrozen balance");
            _balances[from] -= value;
        }
        if (to != address(0)) {
            _balances[to] += value;
        }
        emit Transfer(from, to, value);
    }
}