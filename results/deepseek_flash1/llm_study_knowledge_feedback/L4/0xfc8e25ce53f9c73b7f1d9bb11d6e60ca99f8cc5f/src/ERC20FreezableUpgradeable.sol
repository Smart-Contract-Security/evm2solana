// SPDX-License-Identifier: UNLICENSED

/**
 * @dev Extension of {ERC20Upgradeable} that allows to implement a custodian
 * mechanism that can be managed by an authorized account with the
 * {freeze} function.
 *
 * This mechanism allows a custodian (e.g. a DAO or a
 * well-configured multisig) to freeze and unfreeze the balance
 * of a user.
 *
 * The frozen balance is not available for transfers or approvals
 * to other entities to operate on its behalf if. The frozen balance
 * can be reduced by calling {freeze} again with a lower amount.
 *
 * Taken from https://docs.openzeppelin.com/community-contracts/0.0.1/api/token#ERC20Custodian
 */
abstract contract ERC20FreezableUpgradeable {
    /// @custom:storage-location erc7201:ERC20FreezableUpgradeable.storage
    struct ERC20FreezableUpgradeableStorage {
        /**
         * @dev The amount of tokens frozen by user address.
         */
        mapping(address user => uint256 amount) _frozen;
    }

    ERC20FreezableUpgradeableStorage private _erc20FreezableStorage;

    /**
     * @dev Emitted when tokens are frozen for a user.
     * @param user The address of the user whose tokens were frozen.
     * @param amount The amount of tokens that were frozen.
     */
    event TokensFrozen(address indexed user, uint256 amount);

    /**
     * @dev Emitted when tokens are unfrozen for a user.
     * @param user The address of the user whose tokens were unfrozen.
     * @param amount The amount of tokens that were unfrozen.
     */
    event TokensUnfrozen(address indexed user, uint256 amount);

    /**
     * @dev Modifier to restrict access to freezer accounts only.
     */
    modifier onlyFreezer() {
        require(_isFreezer(_msgSender()), "Not freezer");
        _;
    }

    /**
     * @dev Returns the amount of tokens frozen for a user.
     */
    function frozen(address user) public view virtual returns (uint256) {
        return _erc20FreezableStorage._frozen[user];
    }

    /**
     * @dev Adjusts the amount of tokens frozen for a user.
     * @param user The address of the user whose tokens to freeze.
     * @param amount The amount of tokens frozen.
     *
     * Requirements:
     *
     * - The user must have sufficient unfrozen balance.
     */
    function freeze(address user, uint256 amount) external virtual onlyFreezer {
        require(availableBalance(user) >= amount, "Insufficient unfrozen balance");
        _erc20FreezableStorage._frozen[user] = amount;
        emit TokensFrozen(user, amount);
    }

    /**
     * @dev Returns the available (unfrozen) balance of an account.
     * @param account The address to query the available balance of.
     * @return available The amount of tokens available for transfer.
     */
    function availableBalance(address account) public view returns (uint256 available) {
        available = balanceOf(account) - frozen(account);
    }

    /**
     * @dev Checks if the user is a freezer.
     * @param user The address of the user to check.
     * @return True if the user is authorized, false otherwise.
     */
    function _isFreezer(address user) internal view virtual returns (bool);

    /**
     * @dev Returns the balance of an account.
     * @param account The address to query the balance of.
     * @return The amount of tokens owned by the account.
     */
    function balanceOf(address account) public view virtual returns (uint256);

    /**
     * @dev Returns the message sender.
     * @return The address of the message sender.
     */
    function _msgSender() internal view virtual returns (address);

    /**
     * @dev Updates the balances of two accounts.
     * @param from The address to transfer from.
     * @param to The address to transfer to.
     * @param value The amount of tokens to transfer.
     */
    function _update(address from, address to, uint256 value) internal virtual {
        if (from != address(0)) {
            require(availableBalance(from) >= value, "Insufficient unfrozen balance");
        }
    }
}