// SPDX-License-Identifier: MIT
// OpenZeppelin Contracts (last updated v5.0.0) (utils/Pausable.sol)

import {Initializable} from "../proxy/utils/Initializable.sol";

abstract contract PausableUpgradeable is Initializable {
    struct PausableStorage {
        bool _paused;
    }

    bytes32 private constant PausableStorageLocation = 0xcd5ed15c6e187e77e9aee88184c21f4f2182ab5827cb3b7e07fbedcd63f03300;

    function _getPausableStorage() private pure returns (PausableStorage storage $) {
        // Solang does not support assembly for storage slot access
        // Use a fixed storage slot approach
        bytes32 slot = PausableStorageLocation;
        assembly {
            $.slot := slot
        }
    }

    event Paused(address account);
    event Unpaused(address account);

    function __Pausable_init() internal onlyInitializing {
        __Pausable_init_unchained();
    }

    function __Pausable_init_unchained() internal onlyInitializing {
        PausableStorage storage $ = _getPausableStorage();
        $._paused = false;
    }

    modifier whenNotPaused() {
        _requireNotPaused();
        _;
    }

    modifier whenPaused() {
        _requirePaused();
        _;
    }

    function paused() public view virtual returns (bool) {
        PausableStorage storage $ = _getPausableStorage();
        return $._paused;
    }

    function _requireNotPaused() internal view virtual {
        if (paused()) {
            // Error definitions are not supported on Solana
            // Use a simple revert instead
            revert("EnforcedPause");
        }
    }

    function _requirePaused() internal view virtual {
        if (!paused()) {
            revert("ExpectedPause");
        }
    }

    function _pause() internal virtual whenNotPaused {
        PausableStorage storage $ = _getPausableStorage();
        $._paused = true;
        emit Paused(tx.accounts.dataAccount.key);
    }

    function _unpause() internal virtual whenPaused {
        PausableStorage storage $ = _getPausableStorage();
        $._paused = false;
        emit Unpaused(tx.accounts.dataAccount.key);
    }
}