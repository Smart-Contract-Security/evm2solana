// SPDX-License-Identifier: MIT
// OpenZeppelin Contracts (last updated v5.0.0) (token/ERC20/extensions/ERC20Burnable.sol)

pragma solidity ^0.8.20;

@program_id("11111111111111111111111111111111")
abstract contract ERC20Burnable {
    @payer(payer)
    mapping(address => uint64) private _balances;
    @payer(payer)
    mapping(address => mapping(address => uint64)) private _allowances;
    uint64 private _totalSupply;

    event Transfer(address indexed from, address indexed to, uint64 value);
    event Approval(address indexed owner, address indexed spender, uint64 value);

    function _burn(address account, uint64 value) internal virtual {
        require(account != address(0), "ERC20: burn from the zero address");
        uint64 accountBalance = _balances[account];
        require(accountBalance >= value, "ERC20: burn amount exceeds balance");
        unchecked {
            _balances[account] = accountBalance - value;
            _totalSupply -= value;
        }
        emit Transfer(account, address(0), value);
    }

    function _spendAllowance(address owner, address spender, uint64 value) internal virtual {
        uint64 currentAllowance = _allowances[owner][spender];
        if (currentAllowance != type(uint64).max) {
            require(currentAllowance >= value, "ERC20: insufficient allowance");
            unchecked {
                _allowances[owner][spender] = currentAllowance - value;
            }
        }
    }

    /**
     * @dev Destroys a `value` amount of tokens from the caller.
     *
     * See {ERC20-_burn}.
     */
    function burn(uint64 value) public virtual {
        _burn(tx.accounts.payer.key, value);
    }

    /**
     * @dev Destroys a `value` amount of tokens from `account`, deducting from
     * the caller's allowance.
     *
     * See {ERC20-_burn} and {ERC20-allowance}.
     *
     * Requirements:
     *
     * - the caller must have allowance for ``accounts``'s tokens of at least
     * `value`.
     */
    function burnFrom(address account, uint64 value) public virtual {
        _spendAllowance(account, tx.accounts.payer.key, value);
        _burn(account, value);
    }
}