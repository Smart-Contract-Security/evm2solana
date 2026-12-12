contract ERC20Burnable {
    mapping(address => uint64) private _balances;
    mapping(address => mapping(address => uint64)) private _allowances;
    uint64 private _totalSupply;

    event Transfer(address from, address to, uint64 value);
    event Approval(address owner, address spender, uint64 value);

    function burn(uint64 value) public virtual {
        _burn(tx.accounts.dataAccount.key, value);
    }

    function burnFrom(address account, uint64 value) public virtual {
        _spendAllowance(account, tx.accounts.dataAccount.key, value);
        _burn(account, value);
    }

    function _burn(address account, uint64 value) internal virtual {
        require(account != address(0));
        require(_balances[account] >= value);
        _balances[account] -= value;
        _totalSupply -= value;
        emit Transfer(account, address(0), value);
    }

    function _spendAllowance(address owner, address spender, uint64 value) internal virtual {
        uint64 currentAllowance = _allowances[owner][spender];
        require(currentAllowance >= value);
        _allowances[owner][spender] = currentAllowance - value;
        emit Approval(owner, spender, currentAllowance - value);
    }
}