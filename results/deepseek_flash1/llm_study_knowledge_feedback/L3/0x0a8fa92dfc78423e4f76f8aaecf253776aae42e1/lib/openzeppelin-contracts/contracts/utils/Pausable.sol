// SPDX-License-Identifier: MIT
// OpenZeppelin Contracts (last updated v5.3.0) (utils/Pausable.sol)

abstract contract Pausable {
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

    function paused() public view virtual returns (bool) {
        return _paused;
    }

    function _requireNotPaused() internal view virtual {
        if (paused()) {
            revert();
        }
    }

    function _requirePaused() internal view virtual {
        if (!paused()) {
            revert();
        }
    }

    function _pause() internal virtual whenNotPaused {
        _paused = true;
        emit Paused(tx.accounts.signer.key);
    }

    function _unpause() internal virtual whenPaused {
        _paused = false;
        emit Unpaused(tx.accounts.signer.key);
    }
}