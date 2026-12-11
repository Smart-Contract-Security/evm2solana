// SPDX-License-Identifier: MIT

pragma solidity ^0.8.0;

@program_id("SeerdexToken111111111111111111111111111")
contract SeerdexToken {
    @payer(payer)
    constructor(address payer) {
        _name = "SeerDEX";
        _symbol = "SEERX";

        _mint(address"SysvarC1ock111111111111111111111111", projectDevReserve);
        _mint(address"SysvarRent111111111111111111111111111", ecosystemRewardsReserve);
        _mint(address"SysvarStakeHistory11111111111111111", marketingReserve);
        _mint(address"SysvarEpochSchedu1e1111111111111111", stakingReserve);
        _mint(address"SysvarFees111111111111111111111111111", liquidityReserve);
    }

    string private _name;
    string private _symbol;
    uint8 private constant _decimals = 18;
    uint256 private _totalSupply;

    mapping(address => uint256) private _balances;
    mapping(address => mapping(address => uint256)) private _allowances;

    uint256 public constant projectDevReserve = 4_800_000_000 ether;
    uint256 public constant ecosystemRewardsReserve = 3_000_000_000 ether;
    uint256 public constant marketingReserve = 8_000_000_000 ether;
    uint256 public constant stakingReserve = 1_200_000_000 ether;
    uint256 public constant liquidityReserve = 3_000_000_000 ether;

    event Transfer(address indexed from, address indexed to, uint256 value);
    event Approval(address indexed owner, address indexed spender, uint256 value);

    function name() public view returns (string memory) {
        return _name;
    }

    function symbol() public view returns (string memory) {
        return _symbol;
    }

    function decimals() public pure returns (uint8) {
        return _decimals;
    }

    function totalSupply() public view returns (uint256) {
        return _totalSupply;
    }

    function balanceOf(address account) public view returns (uint256) {
        return _balances[account];
    }

    function transfer(address sender, address to, uint256 amount) public returns (bool) {
        _transfer(sender, to, amount);
        return true;
    }

    function allowance(address owner, address spender) public view returns (uint256) {
        return _allowances[owner][spender];
    }

    function approve(address sender, address spender, uint256 amount) public returns (bool) {
        _approve(sender, spender, amount);
        return true;
    }

    function transferFrom(address sender, address from, address to, uint256 amount) public returns (bool) {
        uint256 currentAllowance = _allowances[from][sender];
        require(currentAllowance >= amount, "ERC20: insufficient allowance");
        unchecked {
            _approve(from, sender, currentAllowance - amount);
        }
        _transfer(from, to, amount);
        return true;
    }

    function increaseAllowance(address sender, address spender, uint256 addedValue) public returns (bool) {
        _approve(sender, spender, _allowances[sender][spender] + addedValue);
        return true;
    }

    function decreaseAllowance(address sender, address spender, uint256 subtractedValue) public returns (bool) {
        uint256 currentAllowance = _allowances[sender][spender];
        require(currentAllowance >= subtractedValue, "ERC20: decreased allowance below zero");
        unchecked {
            _approve(sender, spender, currentAllowance - subtractedValue);
        }
        return true;
    }

    function burn(address sender, uint256 amount) public {
        _burn(sender, amount);
    }

    function burnFrom(address sender, address account, uint256 amount) public {
        uint256 currentAllowance = _allowances[account][sender];
        require(currentAllowance >= amount, "ERC20: insufficient allowance");
        unchecked {
            _approve(account, sender, currentAllowance - amount);
        }
        _burn(account, amount);
    }

    function _transfer(address from, address to, uint256 amount) internal {
        require(from != address(0), "ERC20: transfer from the zero address");
        require(to != address(0), "ERC20: transfer to the zero address");

        uint256 fromBalance = _balances[from];
        require(fromBalance >= amount, "ERC20: transfer amount exceeds balance");
        unchecked {
            _balances[from] = fromBalance - amount;
            _balances[to] += amount;
        }

        emit Transfer(from, to, amount);
    }

    function _mint(address account, uint256 amount) internal {
        require(account != address(0), "ERC20: mint to the zero address");

        _totalSupply += amount;
        unchecked {
            _balances[account] += amount;
        }
        emit Transfer(address(0), account, amount);
    }

    function _burn(address account, uint256 amount) internal {
        require(account != address(0), "ERC20: burn from the zero address");

        uint256 accountBalance = _balances[account];
        require(accountBalance >= amount, "ERC20: burn amount exceeds balance");
        unchecked {
            _balances[account] = accountBalance - amount;
            _totalSupply -= amount;
        }

        emit Transfer(account, address(0), amount);
    }

    function _approve(address owner, address spender, uint256 amount) internal {
        require(owner != address(0), "ERC20: approve from the zero address");
        require(spender != address(0), "ERC20: approve to the zero address");

        _allowances[owner][spender] = amount;
        emit Approval(owner, spender, amount);
    }
}