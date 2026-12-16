contract ERC20Burnable {
    mapping(address => uint64) private _balances;
    mapping(address => mapping(address => uint64)) private _allowances;
    uint64 private _totalSupply;

    event Transfer(address from, address to, uint64 value);
    event Approval(address owner, address spender, uint64 value);

    function totalSupply() public view returns (uint64) {
        return _totalSupply;
    }

    function balanceOf(address account) public view returns (uint64) {
        return _balances[account];
    }

    function allowance(address owner, address spender) public view returns (uint64) {
        return _allowances[owner][spender];
    }

    function _burn(address account, uint64 amount) internal virtual {
        require(account != address(0));
        require(_balances[account] >= amount);
        _balances[account] -= amount;
        _totalSupply -= amount;
        emit Transfer(account, address(0), amount);
    }

    function _spendAllowance(address owner, address spender, uint64 amount) internal virtual {
        uint64 currentAllowance = _allowances[owner][spender];
        require(currentAllowance >= amount);
        _allowances[owner][spender] = currentAllowance - amount;
        emit Approval(owner, spender, currentAllowance - amount);
    }

    @mutableAccount(signer)
    function burn(uint64 amount, address signer) public virtual {
        _burn(signer, amount);
    }

    @mutableAccount(signer)
    function burnFrom(address account, uint64 amount, address signer) public virtual {
        _spendAllowance(account, signer, amount);
        _burn(account, amount);
    }
}