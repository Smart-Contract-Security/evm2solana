// SPDX-License-Identifier: MIT

@program_id("Smi1eShare111111111111111111111111111111111")
contract SmileShare {
    event Transfer(address from, address to, uint64 value);
    event Approval(address owner, address spender, uint64 value);
    event OwnershipTransferred(address previousOwner, address newOwner);

    mapping(address => uint64) private _balances;
    mapping(address => mapping(address => uint64)) private _allowances;

    uint64 private _totalSupply;
    string private _name;
    string private _symbol;
    address private _owner;

    @payer(payer)
    constructor(string name_, string symbol_, address initialOwner) {
        _name = name_;
        _symbol = symbol_;
        require(initialOwner != address(0));
        _owner = initialOwner;
        _mint(initialOwner, 120000000);
    }

    function name() public view returns (string memory) {
        return _name;
    }

    function symbol() public view returns (string memory) {
        return _symbol;
    }

    function decimals() public pure returns (uint8) {
        return 18;
    }

    function totalSupply() public view returns (uint64) {
        return _totalSupply;
    }

    function balanceOf(address account) public view returns (uint64) {
        return _balances[account];
    }

    function transfer(address to, uint64 value) public returns (bool) {
        address sender = tx.accounts.dataAccount.key;
        _transfer(sender, to, value);
        return true;
    }

    function allowance(address owner, address spender) public view returns (uint64) {
        return _allowances[owner][spender];
    }

    function approve(address spender, uint64 value) public returns (bool) {
        address sender = tx.accounts.dataAccount.key;
        _approve(sender, spender, value);
        return true;
    }

    function transferFrom(address from, address to, uint64 value) public returns (bool) {
        address spender = tx.accounts.dataAccount.key;
        _spendAllowance(from, spender, value);
        _transfer(from, to, value);
        return true;
    }

    function burn(uint64 value) public {
        address sender = tx.accounts.dataAccount.key;
        _burn(sender, value);
    }

    function burnFrom(address account, uint64 value) public {
        address sender = tx.accounts.dataAccount.key;
        _spendAllowance(account, sender, value);
        _burn(account, value);
    }

    function owner() public view returns (address) {
        return _owner;
    }

    modifier onlyOwner() {
        require(tx.accounts.dataAccount.key == _owner);
        _;
    }

    function renounceOwnership() public onlyOwner {
        _transferOwnership(address(0));
    }

    function transferOwnership(address newOwner) public onlyOwner {
        require(newOwner != address(0));
        _transferOwnership(newOwner);
    }

    function _transferOwnership(address newOwner) internal {
        address oldOwner = _owner;
        _owner = newOwner;
        emit OwnershipTransferred(oldOwner, newOwner);
    }

    function _transfer(address from, address to, uint64 value) internal {
        require(from != address(0));
        require(to != address(0));
        _update(from, to, value);
    }

    function _update(address from, address to, uint64 value) internal {
        if (from == address(0)) {
            _totalSupply += value;
        } else {
            uint64 fromBalance = _balances[from];
            require(fromBalance >= value);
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

    function _mint(address account, uint64 value) internal {
        require(account != address(0));
        _update(address(0), account, value);
    }

    function _burn(address account, uint64 value) internal {
        require(account != address(0));
        _update(account, address(0), value);
    }

    function _approve(address owner_, address spender, uint64 value) internal {
        require(owner_ != address(0));
        require(spender != address(0));
        _allowances[owner_][spender] = value;
        emit Approval(owner_, spender, value);
    }

    function _spendAllowance(address owner_, address spender, uint64 value) internal {
        uint64 currentAllowance = _allowances[owner_][spender];
        if (currentAllowance != type(uint64).max) {
            require(currentAllowance >= value);
            unchecked {
                _approve(owner_, spender, currentAllowance - value);
            }
        }
    }
}