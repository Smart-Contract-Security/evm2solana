abstract contract ERC20BurnableUpgradeable {
    mapping(address => uint64) internal _balances;
    mapping(address => mapping(address => uint64)) internal _allowances;

    function __ERC20Burnable_init() internal virtual {
    }

    function __ERC20Burnable_init_unchained() internal virtual {
    }

    function burn(uint64 value) public virtual {
        _burn(tx.accounts.dataAccount.key, value);
    }

    function burnFrom(address account, uint64 value) public virtual {
        _spendAllowance(account, tx.accounts.dataAccount.key, value);
        _burn(account, value);
    }

    function _burn(address account, uint64 value) internal virtual {
        require(_balances[account] >= value);
        _balances[account] -= value;
    }

    function _spendAllowance(address owner, address spender, uint64 value) internal virtual {
        uint64 currentAllowance = _allowances[owner][spender];
        require(currentAllowance >= value);
        _allowances[owner][spender] = currentAllowance - value;
    }
}