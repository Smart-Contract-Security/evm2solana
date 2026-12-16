// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

@program_id("TokenV1Eth111111111111111111111111111111111")
contract MyTokenV1Eth {
    string private _name;
    string private _symbol;
    uint8 private constant _DECIMALS = 18;
    mapping(address => uint256) private _balances;
    mapping(address => mapping(address => uint256)) private _allowances;
    uint256 private _totalSupply;
    address private _owner;
    bool private _initialized;

    event Transfer(address indexed from, address indexed to, uint256 value);
    event Approval(address indexed owner, address indexed spender, uint256 value);
    event OwnershipTransferred(address indexed previousOwner, address indexed newOwner);

    modifier onlyOwner(address sender) {
        require(sender == _owner);
        _;
    }

    modifier initializer() {
        require(!_initialized);
        _;
        _initialized = true;
    }

    constructor() {}

    function initialize(
        string memory name_,
        string memory symbol_,
        address initialRecipient,
        uint256 initialSupply,
        address sender
    ) public initializer {
        _name = name_;
        _symbol = symbol_;
        _owner = sender;
        emit OwnershipTransferred(address(0), sender);
        _mint(initialRecipient, initialSupply);
    }

    function name() public view returns (string memory) {
        return _name;
    }

    function symbol() public view returns (string memory) {
        return _symbol;
    }

    function decimals() public pure returns (uint8) {
        return _DECIMALS;
    }

    function totalSupply() public view returns (uint256) {
        return _totalSupply;
    }

    function balanceOf(address account) public view returns (uint256) {
        return _balances[account];
    }

    function transfer(address to, uint256 amount, address sender) public returns (bool) {
        _transfer(sender, to, amount);
        return true;
    }

    function allowance(address ownerAddr, address spender) public view returns (uint256) {
        return _allowances[ownerAddr][spender];
    }

    function approve(address spender, uint256 amount, address sender) public returns (bool) {
        _approve(sender, spender, amount);
        return true;
    }

    function transferFrom(address from, address to, uint256 amount, address sender) public returns (bool) {
        uint256 currentAllowance = _allowances[from][sender];
        require(currentAllowance >= amount);
        unchecked {
            _approve(from, sender, currentAllowance - amount);
        }
        _transfer(from, to, amount);
        return true;
    }

    function owner() public view returns (address) {
        return _owner;
    }

    function renounceOwnership(address sender) public onlyOwner(sender) {
        emit OwnershipTransferred(_owner, address(0));
        _owner = address(0);
    }

    function transferOwnership(address newOwner, address sender) public onlyOwner(sender) {
        require(newOwner != address(0));
        emit OwnershipTransferred(_owner, newOwner);
        _owner = newOwner;
    }

    function _transfer(address from, address to, uint256 amount) internal {
        require(from != address(0));
        require(to != address(0));
        uint256 fromBalance = _balances[from];
        require(fromBalance >= amount);
        unchecked {
            _balances[from] = fromBalance - amount;
            _balances[to] += amount;
        }
        emit Transfer(from, to, amount);
    }

    function _mint(address account, uint256 amount) internal {
        require(account != address(0));
        _totalSupply += amount;
        unchecked {
            _balances[account] += amount;
        }
        emit Transfer(address(0), account, amount);
    }

    function _approve(address ownerAddr, address spender, uint256 amount) internal {
        require(ownerAddr != address(0));
        require(spender != address(0));
        _allowances[ownerAddr][spender] = amount;
        emit Approval(ownerAddr, spender, amount);
    }
}