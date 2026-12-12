// SPDX-License-Identifier: MIT
// OpenZeppelin Contracts (last updated v5.0.0) (utils/ReentrancyGuard.sol)

abstract contract Initializable {
    bool private _initialized;

    modifier onlyInitializing() {
        require(!_initialized);
        _;
    }

    function __Initializable_init() internal onlyInitializing {
        _initialized = true;
    }
}

abstract contract ReentrancyGuardUpgradeable is Initializable {
    uint64 private constant NOT_ENTERED = 1;
    uint64 private constant ENTERED = 2;

    uint64 private _status;

    function __ReentrancyGuard_init() internal onlyInitializing {
        __ReentrancyGuard_init_unchained();
    }

    function __ReentrancyGuard_init_unchained() internal onlyInitializing {
        _status = NOT_ENTERED;
    }

    modifier nonReentrant() {
        _nonReentrantBefore();
        _;
        _nonReentrantAfter();
    }

    function _nonReentrantBefore() private {
        if (_status == ENTERED) {
            revert();
        }
        _status = ENTERED;
    }

    function _nonReentrantAfter() private {
        _status = NOT_ENTERED;
    }

    function _reentrancyGuardEntered() internal view returns (bool) {
        return _status == ENTERED;
    }
}