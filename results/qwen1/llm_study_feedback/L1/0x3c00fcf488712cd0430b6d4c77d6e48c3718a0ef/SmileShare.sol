// SPDX-License-Identifier: MIT

pragma solidity ^0.8.24;

@program_id("Smi1eShareToken1111111111111111111111111111")
contract SmileShare {
    event Transfer(address indexed from, address indexed to, uint256 value);
    event Approval(address indexed owner, address indexed spender, uint256 value);
    event OwnershipTransferred(address indexed previousOwner, address indexed newOwner);

    mapping(address => uint256) private _balances;
    mapping(address => mapping(address => uint256)) private _allowances;
    uint256 private _totalSupply;
    string private _name;
    string private _symbol;
    address private _owner;

    @payer(payer)
    constructor(address initialOwner, address payer) {
        _name = "Smile Share";
        _symbol = "SMILE";
        require(initialOwner != address(0), "OwnableInvalidOwner");
        _owner = initialOwner;
        emit OwnershipTransferred(address(0), initialOwner);
        _mint(initialOwner, 120000000000000e18);
    }

    function name() public view returns (string memory) {
        return _name;
    }

    function symbol() public view returns (string memory) {
        return _symbol;
    }

    function decimals() public view returns (uint8) {
        return 18;
    }

    function totalSupply() public view returns (uint256) {
        return _totalSupply;
    }

    function balanceOf(address account) public view returns (uint256) {
        return _balances[account];
    }

    function transfer(address to, uint256 value) public returns (bool) {
        _transfer(tx.accounts[0].key, to, value);
        return true;
    }

    function allowance(address owner, address spender) public view returns (uint256) {
        return _allowances[owner][spender];
    }

    function approve(address spender, uint256 value) public returns (bool) {
        _approve(tx.accounts[0].key, spender, value, true);
        return true;
    }

    function transferFrom(address from, address to, uint256 value) public returns (bool) {
        _spendAllowance(from, tx.accounts[0].key, value);
        _transfer(from, to, value);
        return true;
    }

    function burn(uint256 value) public {
        _burn(tx.accounts[0].key, value);
    }

    function burnFrom(address account, uint256 value) public {
        _spendAllowance(account, tx.accounts[0].key, value);
        _burn(account, value);
    }

    function owner() public view returns (address) {
        return _owner;
    }

    function renounceOwnership() public {
        _checkOwner();
        _transferOwnership(address(0));
    }

    function transferOwnership(address newOwner) public {
        _checkOwner();
        require(newOwner != address(0), "OwnableInvalidOwner");
        _transferOwnership(newOwner);
    }

    function _checkOwner() internal view {
        require(owner() == tx.accounts[0].key, "OwnableUnauthorizedAccount");
    }

    function _transferOwnership(address newOwner) internal {
        address oldOwner = _owner;
        _owner = newOwner;
        emit OwnershipTransferred(oldOwner, newOwner);
    }

    function _transfer(address from, address to, uint256 value) internal {
        require(from != address(0), "ERC20InvalidSender");
        require(to != address(0), "ERC20InvalidReceiver");
        _update(from, to, value);
    }

    function _update(address from, address to, uint256 value) internal {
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

    function _mint(address account, uint256 value) internal {
        require(account != address(0), "ERC20InvalidReceiver");
        _update(address(0), account, value);
    }

    function _burn(address account, uint256 value) internal {
        require(account != address(0), "ERC20InvalidSender");
        _update(account, address(0), value);
    }

    function _approve(address owner, address spender, uint256 value, bool emitEvent) internal {
        require(owner != address(0), "ERC20InvalidApprover");
        require(spender != address(0), "ERC20InvalidSpender");
        _allowances[owner][spender] = value;
        if (emitEvent) {
            emit Approval(owner, spender, value);
        }
    }

    function _spendAllowance(address owner, address spender, uint256 value) internal {
        uint256 currentAllowance = allowance(owner, spender);
        if (currentAllowance != type(uint256).max) {
            require(currentAllowance >= value, "ERC20InsufficientAllowance");
            unchecked {
                _approve(owner, spender, currentAllowance - value, false);
            }
        }
    }
}