// SPDX-License-Identifier: UNLICENSED

pragma solidity 0.8.22;

abstract contract ERC20FreezableUpgradeable {
    mapping(address => uint256) private _balances;
    mapping(address => mapping(address => uint256)) private _allowances;
    uint256 private _totalSupply;
    string private _name;
    string private _symbol;

    mapping(address => uint256) private _frozen;

    event Transfer(address indexed from, address indexed to, uint256 value);
    event Approval(address indexed owner, address indexed spender, uint256 value);

    event TokensFrozen(address indexed user, uint256 amount);
    event TokensUnfrozen(address indexed user, uint256 amount);

    modifier onlyFreezer(address payer) {
        require(_isFreezer(payer), "ERC20NotFreezer");
        _;
    }

    function name() public view virtual returns (string memory) {
        return _name;
    }

    function symbol() public view virtual returns (string memory) {
        return _symbol;
    }

    function decimals() public view virtual returns (uint8) {
        return 18;
    }

    function totalSupply() public view virtual returns (uint256) {
        return _totalSupply;
    }

    function balanceOf(address account) public view virtual returns (uint256) {
        return _balances[account];
    }

    function transfer(address payer, address to, uint256 value) public virtual returns (bool) {
        address owner = payer;
        _transfer(owner, to, value);
        return true;
    }

    function allowance(address owner, address spender) public view virtual returns (uint256) {
        return _allowances[owner][spender];
    }

    function approve(address payer, address spender, uint256 value) public virtual returns (bool) {
        address owner = payer;
        _approve(owner, spender, value);
        return true;
    }

    function transferFrom(address payer, address from, address to, uint256 value) public virtual returns (bool) {
        address spender = payer;
        _spendAllowance(from, spender, value);
        _transfer(from, to, value);
        return true;
    }

    function _transfer(address from, address to, uint256 value) internal virtual {
        require(from != address(0), "ERC20InvalidSender");
        require(to != address(0), "ERC20InvalidReceiver");
        _update(from, to, value);
    }

    function _update(address from, address to, uint256 value) internal virtual {
        if (from != address(0)) {
            require(availableBalance(from) >= value, "ERC20InsufficientUnfrozenBalance");
        }

        if (from == address(0)) {
            _totalSupply += value;
        } else {
            uint256 fromBalance = _balances[from];
            require(fromBalance >= value, "ERC20InsufficientBalance");
            unchecked {
                _balances[from] = fromBalance - value;
            }
        }

        if (to == address(0)) {
            unchecked {
                _totalSupply -= value;
            }
        } else {
            unchecked {
                _balances[to] += value;
            }
        }

        emit Transfer(from, to, value);
    }

    function _mint(address account, uint256 value) internal virtual {
        require(account != address(0), "ERC20InvalidReceiver");
        _update(address(0), account, value);
    }

    function _burn(address account, uint256 value) internal virtual {
        require(account != address(0), "ERC20InvalidSender");
        _update(account, address(0), value);
    }

    function _approve(address owner, address spender, uint256 value) internal virtual {
        _approve(owner, spender, value, true);
    }

    function _approve(address owner, address spender, uint256 value, bool emitEvent) internal virtual {
        require(owner != address(0), "ERC20InvalidApprover");
        require(spender != address(0), "ERC20InvalidSpender");
        _allowances[owner][spender] = value;
        if (emitEvent) {
            emit Approval(owner, spender, value);
        }
    }

    function _spendAllowance(address owner, address spender, uint256 value) internal virtual {
        uint256 currentAllowance = allowance(owner, spender);
        if (currentAllowance != type(uint256).max) {
            require(currentAllowance >= value, "ERC20InsufficientAllowance");
            unchecked {
                _approve(owner, spender, currentAllowance - value, false);
            }
        }
    }

    function frozen(address user) public view virtual returns (uint256) {
        return _frozen[user];
    }

    function freeze(address payer, address user, uint256 amount) external virtual onlyFreezer(payer) {
        require(availableBalance(user) >= amount, "ERC20InsufficientUnfrozenBalance");
        _frozen[user] = amount;
        emit TokensFrozen(user, amount);
    }

    function availableBalance(address account) public view returns (uint256 available) {
        available = balanceOf(account) - frozen(account);
    }

    function _isFreezer(address user) internal view virtual returns (bool);
}