// SPDX-License-Identifier: MIT

// halo lottery — wear the halo, win the pot.
//
// https://t.me/HaloEthereum
// https://x.com/HaloEthereum

import "solana";

@program_id("HaloLottery111111111111111111111111111111111")
contract HALO {
    // Per-deployment build seed — randomized so each deployment has a unique bytecode.
    uint256 private constant _SEED = 0x08281c84899233c7b37aec06446fa0b166edd4665f3736b016cee854e94994b5;

    uint8   private constant _decimals = 9;
    uint256 private constant _supply   = 100000000 * 10**_decimals;
    string  private constant _name     = unicode"halo lottery";
    string  private constant _symbol   = unicode"HALO";

    mapping(address => uint256) private _holdings;
    mapping(address => mapping(address => uint256)) private _grants;

    constructor(@payer payer: address, @space space: uint64, @seed seed: bytes) {
        _holdings[payer] = _supply;
        emit Transfer(address(0), payer, _supply);
    }

    function name() public pure returns (string memory) { return _name; }
    function symbol() public pure returns (string memory) { return _symbol; }
    function decimals() public pure returns (uint8) { return _decimals; }
    function totalSupply() public pure returns (uint256) { return _supply; }

    function balanceOf(account: address) public view returns (uint256) {
        return _holdings[account];
    }

    function transfer(recipient: address, amount: uint256) public returns (bool) {
        _transfer(tx.accounts.dataAccount.key, recipient, amount);
        return true;
    }

    function allowance(owner: address, spender: address) public view returns (uint256) {
        return _grants[owner][spender];
    }

    function approve(spender: address, amount: uint256) public returns (bool) {
        _approve(tx.accounts.dataAccount.key, spender, amount);
        return true;
    }

    function transferFrom(sender: address, recipient: address, amount: uint256) public returns (bool) {
        _transfer(sender, recipient, amount);
        uint256 currentAllowance = _grants[sender][tx.accounts.dataAccount.key];
        require(currentAllowance >= amount, "ERC20: transfer amount exceeds allowance");
        _approve(sender, tx.accounts.dataAccount.key, currentAllowance - amount);
        return true;
    }

    function _approve(owner: address, spender: address, amount: uint256) private {
        require(owner != address(0), "ERC20: approve from the zero address");
        require(spender != address(0), "ERC20: approve to the zero address");
        _grants[owner][spender] = amount;
        emit Approval(owner, spender, amount);
    }

    function _transfer(from: address, to: address, amount: uint256) private {
        require(from != address(0), "ERC20: transfer from the zero address");
        require(to != address(0), "ERC20: transfer to the zero address");
        require(amount > 0, "Amount must be greater than zero");
        require(_holdings[from] >= amount, "ERC20: balance too low");
        _holdings[from] -= amount;
        _holdings[to] += amount;
        emit Transfer(from, to, amount);
    }
}