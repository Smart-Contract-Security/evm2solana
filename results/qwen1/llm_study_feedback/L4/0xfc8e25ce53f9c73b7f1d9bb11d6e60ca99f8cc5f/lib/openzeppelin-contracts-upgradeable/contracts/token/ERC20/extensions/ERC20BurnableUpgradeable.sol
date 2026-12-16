// SPDX-License-Identifier: MIT
// OpenZeppelin Contracts (last updated v5.0.0) (token/ERC20/extensions/ERC20Burnable.sol)

pragma solidity ^0.8.20;

abstract contract ERC20BurnableUpgradeable {
    function __ERC20Burnable_init() internal virtual {
    }

    function __ERC20Burnable_init_unchained() internal virtual {
    }

    /**
     * @dev Destroys a `value` amount of tokens from the caller.
     *
     * See {ERC20-_burn}.
     */
    function burn(address sender, uint256 value) public virtual {
        _burn(sender, value);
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
    function burnFrom(address account, address spender, uint256 value) public virtual {
        _spendAllowance(account, spender, value);
        _burn(account, value);
    }

    function _burn(address account, uint256 value) internal virtual;
    function _spendAllowance(address owner, address spender, uint256 value) internal virtual;
}