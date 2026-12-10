// SPDX-License-Identifier: Apache-2.0
pragma solidity >=0.8.0;

abstract contract TokenRouter {
    uint256 public scaleNumerator;
    uint256 public scaleDenominator;
    address public mailbox;

    constructor(uint256 _scaleNumerator, uint256 _scaleDenominator, address _mailbox) {
        scaleNumerator = _scaleNumerator;
        scaleDenominator = _scaleDenominator;
        mailbox = _mailbox;
    }

    function token() public view virtual returns (address);
    function _transferFromSender(uint256 _amount) internal virtual;
    function _transferTo(address _recipient, uint256 _amount) internal virtual;
}

struct Quote {
    uint256 amount;
}

contract HypERC20 is TokenRouter {
    mapping(address => uint256) private _balances;
    mapping(address => mapping(address => uint256)) private _allowances;
    uint256 private _totalSupply;
    string private _name;
    string private _symbol;
    uint8 private _decimals;
    bool private _initialized;

    address public hook;
    address public interchainSecurityModule;
    address public owner;

    event Transfer(address indexed from, address indexed to, uint256 value);
    event Approval(address indexed owner, address indexed spender, uint256 value);

    constructor(
        uint8 __decimals,
        uint256 _scaleNumerator,
        uint256 _scaleDenominator,
        address _mailbox
    ) TokenRouter(_scaleNumerator, _scaleDenominator, _mailbox) {
        _decimals = __decimals;
    }

    modifier initializer() {
        require(!_initialized, "Already initialized");
        _initialized = true;
        _;
    }

    function initialize(
        uint256 totalSupply_,
        string memory name_,
        string memory symbol_,
        address _hook,
        address _interchainSecurityModule,
        address _owner
    ) public initializer {
        _name = name_;
        _symbol = symbol_;
        _mint(msg.sender, totalSupply_);
        hook = _hook;
        interchainSecurityModule = _interchainSecurityModule;
        owner = _owner;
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

    function transfer(address to, uint256 amount) public returns (bool) {
        _transfer(msg.sender, to, amount);
        return true;
    }

    function allowance(address ownerAddr, address spender) public view returns (uint256) {
        return _allowances[ownerAddr][spender];
    }

    function approve(address spender, uint256 amount) public returns (bool) {
        _approve(msg.sender, spender, amount);
        return true;
    }

    function transferFrom(address from, address to, uint256 amount) public returns (bool) {
        uint256 currentAllowance = _allowances[from][msg.sender];
        require(currentAllowance >= amount, "ERC20: insufficient allowance");
        unchecked {
            _approve(from, msg.sender, currentAllowance - amount);
        }
        _transfer(from, to, amount);
        return true;
    }

    function _transfer(address from, address to, uint256 amount) internal {
        require(from != address(0), "ERC20: transfer from zero");
        require(to != address(0), "ERC20: transfer to zero");
        uint256 fromBalance = _balances[from];
        require(fromBalance >= amount, "ERC20: insufficient balance");
        unchecked {
            _balances[from] = fromBalance - amount;
            _balances[to] += amount;
        }
        emit Transfer(from, to, amount);
    }

    function _mint(address account, uint256 amount) internal {
        require(account != address(0), "ERC20: mint to zero");
        _totalSupply += amount;
        unchecked {
            _balances[account] += amount;
        }
        emit Transfer(address(0), account, amount);
    }

    function _burn(address account, uint256 amount) internal {
        require(account != address(0), "ERC20: burn from zero");
        uint256 accountBalance = _balances[account];
        require(accountBalance >= amount, "ERC20: burn exceeds balance");
        unchecked {
            _balances[account] = accountBalance - amount;
            _totalSupply -= amount;
        }
        emit Transfer(account, address(0), amount);
    }

    function _approve(address ownerAddr, address spender, uint256 amount) internal {
        require(ownerAddr != address(0), "ERC20: approve from zero");
        require(spender != address(0), "ERC20: approve to zero");
        _allowances[ownerAddr][spender] = amount;
        emit Approval(ownerAddr, spender, amount);
    }

    function token() public view override returns (address) {
        return address(this);
    }

    function _transferFromSender(uint256 _amount) internal virtual override {
        _burn(msg.sender, _amount);
    }

    function _transferTo(address _recipient, uint256 _amount) internal override {
        _mint(_recipient, _amount);
    }
}