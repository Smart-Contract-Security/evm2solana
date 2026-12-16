//SPDX-License-Identifier: UNLICENSED

import 'solana';

interface IERC20 {
    function totalSupply() external view returns (uint64);
    function balanceOf(address who) external view returns (uint64);
    function allowance(address _owner, address spender) external view returns (uint64);
    function transfer(address to, uint64 value) external returns (bool);
    function approve(address spender, uint64 value) external returns (bool);
    function transferFrom(address from, address to, uint64 value) external returns (bool);

    event Transfer(address from, address to, uint64 value);
    event Approval(address owner, address spender, uint64 value);
}

abstract contract Context {
    function _msgSender() internal view virtual returns (address) {
        return tx.accounts.payer.key;
    }

    function _msgData() internal view virtual returns (bytes calldata) {
        return msg.data;
    }
}

@program_id("TokenErc2OProgram1111111111111111111111111")
contract Erc20 is Context, IERC20 {
    mapping(address => uint64) internal _balances;
    mapping(address => mapping(address => uint64)) internal _allowed;

    uint64 public totalSupply;
    string public symbol;
    string public name;
    uint8 public decimals;

    @payer(payer)
    @space(512)
    constructor(
        string memory _symbol,
        string memory _name,
        uint8 _decimals,
        uint64 _totalSupply
    ) {
        symbol = _symbol;
        name = _name;
        decimals = _decimals;
        totalSupply = _totalSupply;
        address sender = tx.accounts.payer.key;
        _balances[sender] += _totalSupply;
        emit Transfer(address(0), sender, _totalSupply);
    }

    /**
     * @dev Gets the balance of the specified address.
     * @param _owner The address to query the balance of.
     * @return An uint64 representing the amount owned by the passed address.
     */
    @account(payer)
    @account(_owner)
    function balanceOf(
        address _owner
    ) external view override returns (uint64) {
        return _balances[_owner];
    }

    /**
     * @dev Function to check the amount of tokens that an owner allowed to a spender.
     * @param _owner address The address which owns the funds.
     * @param spender address The address which will spend the funds.
     * @return A uint64 specifying the amount of tokens still available for the spender.
     */
    @account(payer)
    @account(_owner)
    @account(spender)
    function allowance(
        address _owner,
        address spender
    ) external view override returns (uint64) {
        return _allowed[_owner][spender];
    }

    /**
     * @dev Transfer token for a specified address
     * @param to The address to transfer to.
     * @param value The amount to be transferred.
     */
    @account(payer)
    @account(to)
    function transfer(
        address to,
        uint64 value
    ) external override returns (bool) {
        address sender = tx.accounts.payer.key;
        _transfer(sender, to, value);
        return true;
    }

    /**
     * @dev Approve the passed address to spend the specified amount of tokens on behalf of msg.sender.
     * Beware that changing an allowance with this method brings the risk that someone may use both the old
     * and the new allowance by unfortunate transaction ordering. One possible solution to mitigate this
     * race condition is to first reduce the spender's allowance to 0 and set the desired value afterwards:
     * https://github.com/ethereum/EIPs/issues/20#issuecomment-263524729
     * @param spender The address which will spend the funds.
     * @param value The amount of tokens to be spent.
     */
    @account(payer)
    @account(spender)
    function approve(
        address spender,
        uint64 value
    ) external override returns (bool) {
        require(spender != address(0));
        address sender = tx.accounts.payer.key;
        _allowed[sender][spender] = value;
        emit Approval(sender, spender, value);
        return true;
    }

    @account(payer)
    @account(from)
    @account(to)
    function transferFrom(
        address from,
        address to,
        uint64 value
    ) external override returns (bool) {
        address sender = tx.accounts.payer.key;
        _allowed[from][sender] = _allowed[from][sender] - value;
        _transfer(from, to, value);
        emit Approval(from, sender, _allowed[from][sender]);
        return true;
    }

    function _transfer(address from, address to, uint64 value) private {
        require(to != address(0));
        require(from != to);
        _balances[from] -= value;
        _balances[to] += value;
        emit Transfer(from, to, value);
    }
}