// SPDX-License-Identifier: MIT
abstract contract PausableUpgradeable {
    bool private _paused;

    event Paused(address account);
    event Unpaused(address account);

    modifier whenNotPaused() {
        _requireNotPaused();
        _;
    }

    modifier whenPaused() {
        _requirePaused();
        _;
    }

    function __Pausable_init() internal virtual {
    }

    function __Pausable_init_unchained() internal virtual {
    }

    function paused() public view virtual returns (bool) {
        return _paused;
    }

    function _requireNotPaused() internal view virtual {
        require(!_paused);
    }

    function _requirePaused() internal view virtual {
        require(_paused);
    }

    function _pause() internal virtual whenNotPaused {
        _paused = true;
        emit Paused(tx.accounts.dataAccount.key);
    }

    function _unpause() internal virtual whenPaused {
        _paused = false;
        emit Unpaused(tx.accounts.dataAccount.key);
    }
}