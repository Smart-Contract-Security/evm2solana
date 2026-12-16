// SPDX-License-Identifier: MIT
// OpenZeppelin Contracts (last updated v5.3.0) (utils/Pausable.sol)

abstract contract PausableUpgradeable {
    bool private _paused;
    bool private _initialized;

    modifier onlyInitializing() {
        require(!_initialized);
        _;
    }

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

    function __Pausable_init() internal onlyInitializing {
        _initialized = true;
    }

    function __Pausable_init_unchained() internal onlyInitializing {
    }

    function paused() public view virtual returns (bool) {
        return _paused;
    }

    function _requireNotPaused() internal view virtual {
        require(!paused());
    }

    function _requirePaused() internal view virtual {
        require(paused());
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