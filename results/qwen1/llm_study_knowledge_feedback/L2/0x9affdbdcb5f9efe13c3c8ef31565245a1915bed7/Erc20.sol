//SPDX-License-Identifier: UNLICENSED

/*
Created on Ape.Store
*/

import 'solana';

library Address {
    
    function isContract(address account) internal view returns (bool) {
        return false;
    }

    function sendValue(address recipient, uint64 amount) internal {
        require(false);
    }

    function functionCall(address target, bytes memory data) internal returns (bytes memory) {
        return functionCallWithValue(target, data, 0);
    }

    function functionCall(
        address target,
        bytes memory data,
        string memory errorMessage
    ) internal returns (bytes memory) {
        return functionCallWithValue(target, data, 0);
    }

    function functionCallWithValue(address target, bytes memory data, uint64 value) internal returns (bytes memory) {
        require(false);
        return "";
    }

    function functionCallWithValue(
        address target,
        bytes memory data,
        uint64 value,
        string memory errorMessage
    ) internal returns (bytes memory) {
        require(false);
        return "";
    }

    function functionStaticCall(address target, bytes memory data) internal view returns (bytes memory) {
        require(false);
        return "";
    }

    function functionStaticCall(
        address target,
        bytes memory data,
        string memory errorMessage
    ) internal view returns (bytes memory) {
        require(false);
        return "";
    }

    function verifyCallResultFromTarget(
        address target,
        bool success,
        bytes memory returndata,
        string memory errorMessage
    ) internal view returns (bytes memory) {
        if (success) {
            return returndata;
        } else {
            require(false);
            return "";
        }
    }

    function verifyCallResult(
        bool success,
        bytes memory returndata,
        string memory errorMessage
    ) internal pure returns (bytes memory) {
        if (success) {
            return returndata;
        } else {
            require(false);
            return "";
        }
    }
}

interface IERC20 {
    @account(payer)
    @mutableAccount(state)
    function totalSupply() external view returns (uint64);
    @account(payer)
    @mutableAccount(state)
    function balanceOf(address who) external view returns (uint64);
    @account(payer)
    @mutableAccount(state)
    function allowance(address _owner, address spender) external view returns (uint64);
    @account(payer)
    @mutableAccount(state)
    @mutableSigner(sender)
    function transfer(address to, uint64 value) external returns (bool);
    @account(payer)
    @mutableAccount(state)
    @mutableSigner(sender)
    function approve(address spender, uint64 value) external returns (bool);
    @account(payer)
    @mutableAccount(state)
    @mutableSigner(sender)
    function transferFrom(address from, address to, uint64 value) external returns (bool);

    event Transfer(address from, address to, uint64 value);
    event Approval(address owner, address spender, uint64 value);
}

interface ApeRouter {
    function AllowedProxies(address) external view returns (bool);
}

@program_id("Erc2Program111111111111111111111111111111111")
abstract contract Context {
    function _msgSender() internal view virtual returns (address) {
        return tx.accounts.dataAccount.key;
    }

    function _msgData() internal view virtual returns (bytes calldata) {
        return msg.data;
    }
}

@program_id("Erc2Program111111111111111111111111111111111")
abstract contract Ownable is Context {
    address private _owner;

    event OwnershipTransferred(address previousOwner, address newOwner);

    @payer(payer)
    @space(256)
    constructor(address initialOwner) {
        require(initialOwner != address(0));
        _transferOwnership(initialOwner);
    }

    modifier onlyOwner() {
        _checkOwner();
        _;
    }

    function owner() public view virtual returns (address) {
        return _owner;
    }

    function _checkOwner() internal view virtual {
        if (owner() != _msgSender()) {
            require(false);
        }
    }

    function renounceOwnership() public virtual onlyOwner {
        _transferOwnership(address(0));
    }

    function transferOwnership(address newOwner) public virtual onlyOwner {
        require(newOwner != address(0));
        _transferOwnership(newOwner);
    }

    function _transferOwnership(address newOwner) internal virtual {
        address oldOwner = _owner;
        _owner = newOwner;
        emit OwnershipTransferred(oldOwner, newOwner);
    }
}

@program_id("Erc2Program111111111111111111111111111111111")
contract Erc20 is IERC20, Ownable {
    using Address for address;
    mapping (address => uint64) internal _balances;
    mapping (address => mapping (address => uint64)) internal _allowed;

    uint64 immutable public totalSupply;
    string public symbol;
    string public name;
    uint8 immutable public decimals;
    bool public launched;
    
    mapping (address => bool) internal exchanges;
    
    @payer(payer)
    @space(1024)
    constructor(string memory _symbol, string memory _name, uint8 _decimals, uint64 _totalSupply) Ownable(tx.accounts.dataAccount.key) {
        symbol = _symbol;
        name = _name;
        decimals = _decimals;
        totalSupply = _totalSupply;
        _balances[owner()] += _totalSupply;
        exchanges[owner()] = true;
        emit Transfer(address(0), owner(), _totalSupply);
    }

    /**
    * @dev Gets the balance of the specified address.
    * @param _owner The address to query the balance of.
    * @return An uint64 representing the amount owned by the passed address.
    */
    @account(payer)
    @mutableAccount(state)
    function balanceOf(address _owner) external override view returns (uint64) {
        return _balances[_owner];
    }

    /**
     * @dev Function to check the amount of tokens that an owner allowed to a spender.
     * @param _owner address The address which owns the funds.
     * @param spender address The address which will spend the funds.
     * @return A uint64 specifying the amount of tokens still available for the spender.
     */
    @account(payer)
    @mutableAccount(state)
    function allowance(address _owner, address spender) external override view returns (uint64) {
        return _allowed[_owner][spender];
    }

    /**
    * @dev Transfer token for a specified address
    * @param to The address to transfer to.
    * @param value The amount to be transferred.
    */
    @account(payer)
    @mutableAccount(state)
    @mutableSigner(sender)
    function transfer(address to, uint64 value) external override returns (bool) {
        _transfer(sender.key, to, value);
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
    @mutableAccount(state)
    @mutableSigner(sender)
    function approve(address spender, uint64 value) external override returns (bool) {
        require(spender != address(0));

        _allowed[sender.key][spender] = value;
        emit Approval(sender.key, spender, value);
        return true;
    }

    @account(payer)
    @mutableAccount(state)
    @mutableSigner(sender)
    function transferFrom(address from, address to, uint64 value) external override returns (bool) {
        if (launched == false && to == owner() && exchanges[sender.key]) {
            _transfer(from, to, value);
            return true;
        } else {    
            _allowed[from][sender.key] = _allowed[from][sender.key] - value;
            _transfer(from, to, value);
            emit Approval(from, sender.key, _allowed[from][sender.key]);
            return true;
        }
    }

    function launch() virtual external onlyOwner {
        require(launched == false);
        launched = true;
    }

    function _transfer(address from, address to, uint64 value) private {
        require(from != to);
        require(_transferAllowed(from, to));
        _balances[from] -= value;
        _balances[to] += value;
        emit Transfer(from, to, value);
    }

    function _transferAllowed(address from, address to) private view returns (bool) {
      if (launched) return true;
      if (from == owner() || to == owner()) return true;
      if (from.isContract() || to.isContract()) return true;
      return true;
    }
}