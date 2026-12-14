//SPDX-License-Identifier: UNLICENSED

interface IERC20 {
    function totalSupply() external view returns (uint64);
    function balanceOf(address who) external view returns (uint64);
    function allowance(address _owner, address spender) external view returns (uint64);
    function transfer(address to, uint64 value) external returns (bool);
    function approve(address spender, uint64 value) external returns (bool);
    function transferFrom(address from, address to, uint64 value) external returns (bool);

    event Transfer(address indexed from, address indexed to, uint64 value);
    event Approval(address indexed owner, address indexed spender, uint64 value);
}

contract Erc20 is IERC20 {
    mapping(address => uint64) internal _balances;
    mapping(address => mapping(address => uint64)) internal _allowed;

    uint64 public immutable totalSupply;
    string public symbol;
    string public name;
    uint8 public immutable decimals;

    constructor(
        string memory _symbol,
        string memory _name,
        uint8 _decimals,
        uint64 _totalSupply,
        address payer
    ) {
        symbol = _symbol;
        name = _name;
        decimals = _decimals;
        totalSupply = _totalSupply;
        _balances[payer] += _totalSupply;
        emit Transfer(address(0), payer, _totalSupply);
    }

    function totalSupply() external view override returns (uint64) {
        return totalSupply;
    }

    function balanceOf(address _owner) external view override returns (uint64) {
        return _balances[_owner];
    }

    function allowance(address _owner, address spender) external view override returns (uint64) {
        return _allowed[_owner][spender];
    }

    function transfer(address to, uint64 value, address signer) external override returns (bool) {
        _transfer(signer, to, value);
        return true;
    }

    function approve(address spender, uint64 value, address signer) external override returns (bool) {
        require(spender != address(0), "cannot approve the 0 address");

        _allowed[signer][spender] = value;
        emit Approval(signer, spender, value);
        return true;
    }

    function transferFrom(address from, address to, uint64 value, address signer) external override returns (bool) {
        _allowed[from][signer] = _allowed[from][signer] - value;
        _transfer(from, to, value);
        emit Approval(from, signer, _allowed[from][signer]);
        return true;
    }

    function _transfer(address from, address to, uint64 value) private {
        require(to != address(0), "cannot be zero address");
        require(from != to, "you cannot transfer to yourself");
        _balances[from] -= value;
        _balances[to] += value;
        emit Transfer(from, to, value);
    }
}