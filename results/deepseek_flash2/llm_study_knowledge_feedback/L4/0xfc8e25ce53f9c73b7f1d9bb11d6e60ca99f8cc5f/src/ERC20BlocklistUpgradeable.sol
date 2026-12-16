// SPDX-License-Identifier: UNLICENSED

/**
 * @dev Extension of {ERC20Upgradeable} that allows to implement a blocklist
 * mechanism that can be managed by an authorized account with the
 * {_blockUser} and {_unblockUser} functions.
 *
 * The blocklist provides the guarantee to the contract owner
 * (e.g. a DAO or a well-configured multisig) that any account won't be
 * able to execute transfers or approvals to other entities to operate
 * on its behalf if {_blockUser} was not called with such account as an
 * argument. Similarly, the account will be unblocked again if
 * {_unblockUser} is called.
 */
abstract contract ERC20BlocklistUpgradeable {
    /// @custom:storage-location erc7201:ERC20BlocklistUpgradeable.storage
    struct ERC20BlocklistUpgradeableStorage {
        /**
         * @dev Blocked status of addresses. True if blocked, False otherwise.
         */
        mapping(address user => bool) _blocked;
    }

    // keccak256(abi.encode(uint256(keccak256("ERC20BlocklistUpgradeable.storage")) - 1)) & ~bytes32(uint256(0xff))
    bytes32 private constant ERC20BlocklistUpgradeableStorageLocation =
        0x943d6f0aae33a11bdac5b1e1fa272eeefbfbb201792466fc6e6bfcdac78e2f00;

    ERC20BlocklistUpgradeableStorage private _storage;

    function _getERC20BlocklistStorage() private view returns (ERC20BlocklistUpgradeableStorage storage) {
        return _storage;
    }

    /**
     * @dev Emitted when a user is blocked.
     */
    event UserBlocked(address indexed user);

    /**
     * @dev Emitted when a user is unblocked.
     */
    event UserUnblocked(address indexed user);

    /**
     * @dev Returns the blocked status of an account.
     */
    function blocked(address account) public view virtual returns (bool) {
        ERC20BlocklistUpgradeableStorage storage $ = _getERC20BlocklistStorage();
        return $._blocked[account];
    }

    /**
     * @dev Blocks a user from receiving and transferring tokens, including minting and burning.
     */
    function _blockUser(address user) internal virtual returns (bool) {
        bool isBlocked = blocked(user);
        if (!isBlocked) {
            ERC20BlocklistUpgradeableStorage storage $ = _getERC20BlocklistStorage();
            $._blocked[user] = true;
            emit UserBlocked(user);
        }
        return isBlocked;
    }

    /**
     * @dev Unblocks a user from receiving and transferring tokens, including minting and burning.
     */
    function _unblockUser(address user) internal virtual returns (bool) {
        bool isBlocked = blocked(user);
        if (isBlocked) {
            ERC20BlocklistUpgradeableStorage storage $ = _getERC20BlocklistStorage();
            $._blocked[user] = false;
            emit UserUnblocked(user);
        }
        return isBlocked;
    }

    /**
     * @dev Checks if an account is blocked and reverts if so.
     */
    function _checkNotBlocked(address account) internal view virtual {
        if (blocked(account)) {
            revert("ERC20Blocked");
        }
    }

    /**
     * @dev Hook that is called before any transfer of tokens. This includes
     * minting and burning.
     */
    function _beforeTokenTransfer(address from, address to, uint256 value) internal virtual {
        _checkNotBlocked(from);
        _checkNotBlocked(to);
    }

    /**
     * @dev Hook that is called before any approval.
     */
    function _beforeTokenApproval(address owner, address spender, uint256 value) internal virtual {
        _checkNotBlocked(owner);
    }
}