// SPDX-License-Identifier: MIT

import "solana";

abstract contract Context {
    function _msgSender() internal view virtual returns (address) {
        return tx.accounts.dataAccount.key;
    }
}

interface IERC20 {
    function totalSupply() external view returns (uint64);
    function balanceOf(address account) external view returns (uint64);
    function transfer(address recipient, uint64 amount) external returns (bool);
    function allowance(address owner, address spender) external view returns (uint64);
    function approve(address spender, uint64 amount) external returns (bool);
    function transferFrom(address sender, address recipient, uint64 amount) external returns (bool);
    event Transfer(address from, address to, uint64 value);
    event Approval(address owner, address spender, uint64 value);
}

@program_id("HaL1111111111111111111111111111111111111111")
contract HALO is Context, IERC20 {
    uint64 private constant _SEED = 0x08281c84899233c7;

    uint8   private constant _decimals = 9;
    uint64 private constant _supply   = 100000000 * 10**_decimals;
    string  private constant _name     = unicode"halo lottery";
    string  private constant _symbol   = unicode"HALO";

    mapping(address => uint64) private _holdings;
    mapping(address => mapping(address => uint64)) private _grants;

    @payer(payer)
    constructor() {
        address sender = _msgSender();
        _holdings[sender] = _supply;
        emit Transfer(address(0), sender, _supply);
    }

    function name() public pure returns (string memory) { return _name; }
    function symbol() public pure returns (string memory) { return _symbol; }
    function decimals() public pure returns (uint8) { return _decimals; }
    function totalSupply() public pure override returns (uint64) { return _supply; }

    function balanceOf(address account) public view override returns (uint64) {
        return _holdings[account];
    }

    function transfer(address recipient, uint64 amount) public override returns (bool) {
        _transfer(_msgSender(), recipient, amount);
        return true;
    }

    function allowance(address owner, address spender) public view override returns (uint64) {
        return _grants[owner][spender];
    }

    function approve(address spender, uint64 amount) public override returns (bool) {
        _approve(_msgSender(), spender, amount);
        return true;
    }

    function transferFrom(address sender, address recipient, uint64 amount) public override returns (bool) {
        _transfer(sender, recipient, amount);
        uint64 currentAllowance = _grants[sender][_msgSender()];
        require(currentAllowance >= amount);
        _approve(sender, _msgSender(), currentAllowance - amount);
        return true;
    }

    function _approve(address owner, address spender, uint64 amount) private {
        require(owner != address(0));
        require(spender != address(0));
        _grants[owner][spender] = amount;
        emit Approval(owner, spender, amount);
    }

    function _transfer(address from, address to, uint64 amount) private {
        require(from != address(0));
        require(to != address(0));
        require(amount > 0);
        require(_holdings[from] >= amount);
        _holdings[from] -= amount;
        _holdings[to] += amount;
        emit Transfer(from, to, amount);
    }
}