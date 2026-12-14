// SPDX-License-Identifier: MIT
// OpenZeppelin Contracts (last updated v5.5.0) (utils/ReentrancyGuard.sol)

abstract contract ReentrancyGuard {
    uint256 private constant NOT_ENTERED = 1;
    uint256 private constant ENTERED = 2;

    // Storage slot for reentrancy guard state
    // Using a fixed storage slot via a private constant
    bytes32 private constant REENTRANCY_GUARD_STORAGE =
        0x9b779b17422d0df92223018b32b4d1fa46e071723d6817e2486d003becc55f00;

    // Solana storage variable for reentrancy guard state
    uint256 private _reentrancyGuardState;

    constructor() {
        _reentrancyGuardState = NOT_ENTERED;
    }

    modifier nonReentrant() {
        _nonReentrantBefore();
        _;
        _nonReentrantAfter();
    }

    modifier nonReentrantView() {
        _nonReentrantBeforeView();
        _;
    }

    function _nonReentrantBeforeView() private view {
        if (_reentrancyGuardEntered()) {
            revert();
        }
    }

    function _nonReentrantBefore() private {
        _nonReentrantBeforeView();
        _reentrancyGuardState = ENTERED;
    }

    function _nonReentrantAfter() private {
        _reentrancyGuardState = NOT_ENTERED;
    }

    function _reentrancyGuardEntered() internal view returns (bool) {
        return _reentrancyGuardState == ENTERED;
    }

    function _reentrancyGuardStorageSlot() internal pure virtual returns (bytes32) {
        return REENTRANCY_GUARD_STORAGE;
    }

    // Direct storage access functions using Solana-compatible approach
    function _getReentrancyGuardStorage() private view returns (uint256 value) {
        return _reentrancyGuardState;
    }

    function _setReentrancyGuardStorage(uint256 value) private {
        _reentrancyGuardState = value;
    }
}