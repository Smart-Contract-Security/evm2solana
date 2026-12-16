// SPDX-License-Identifier: BUSL-1.1
pragma solidity ^0.8.23;

@program_id("WStPT11111111111111111111111111111111111111")
contract WrappedStellarPT {
    string private _name;
    string private _symbol;
    uint8 private _decimals;
    uint256 public maturity;
    string public stellarPtAddress;
    address public bridge;
    bool private _initialized;

    mapping(address => uint256) private _balances;
    mapping(address => mapping(address => uint256)) private _allowances;
    uint256 private _totalSupply;

    event Transfer(address indexed from, address indexed to, uint256 value);
    event Approval(address indexed owner, address indexed spender, uint256 value);

    modifier onlyBridge(address sender) {
        require(sender == bridge, "OnlyBridge");
        _;
    }

    constructor() {
        _initialized = true;
    }

    function initialize(
        string memory name_,
        string memory symbol_,
        uint8 decimals_,
        uint256 maturity_,
        string memory stellarPtAddress_,
        address bridge_
    ) external {
        require(!_initialized, "AlreadyInitialized");
        _initialized = true;
        _name = name_;
        _symbol = symbol_;
        _decimals = decimals_;
        maturity = maturity_;
        stellarPtAddress = stellarPtAddress_;
        bridge = bridge_;
    }

    function name() public view returns (string memory) {
        return _name;
    }

    function symbol() public view returns (string memory) {
        return _symbol;
    }

    function decimals() public view returns (uint8) {
        return _decimals;
    }

    function totalSupply() public view returns (uint256) {
        return _totalSupply;
    }

    function balanceOf(address account) public view returns (uint256) {
        return _balances[account];
    }

    function allowance(address owner, address spender) public view returns (uint256) {
        return _allowances[owner][spender];
    }

    function transfer(address sender, address to, uint256 amount) public returns (bool) {
        _transfer(sender, to, amount);
        return true;
    }

    function approve(address sender, address spender, uint256 amount) public returns (bool) {
        _allowances[sender][spender] = amount;
        emit Approval(sender, spender, amount);
        return true;
    }

    function transferFrom(address sender, address from, address to, uint256 amount) public returns (bool) {
        uint256 currentAllowance = _allowances[from][sender];
        require(currentAllowance >= amount, "InsufficientAllowance");
        unchecked {
            _allowances[from][sender] = currentAllowance - amount;
        }
        _transfer(from, to, amount);
        return true;
    }

    function mint(address sender, address to, uint256 amount) external onlyBridge(sender) {
        _mint(to, amount);
    }

    function burn(address sender, address from, uint256 amount) external onlyBridge(sender) {
        _burn(from, amount);
    }

    function _transfer(address from, address to, uint256 amount) internal {
        uint256 fromBalance = _balances[from];
        require(fromBalance >= amount, "InsufficientBalance");
        unchecked {
            _balances[from] = fromBalance - amount;
            _balances[to] += amount;
        }
        emit Transfer(from, to, amount);
    }

    function _mint(address to, uint256 amount) internal {
        _totalSupply += amount;
        unchecked {
            _balances[to] += amount;
        }
        emit Transfer(address(0), to, amount);
    }

    function _burn(address from, uint256 amount) internal {
        uint256 fromBalance = _balances[from];
        require(fromBalance >= amount, "InsufficientBalance");
        unchecked {
            _balances[from] = fromBalance - amount;
            _totalSupply -= amount;
        }
        emit Transfer(from, address(0), amount);
    }
}