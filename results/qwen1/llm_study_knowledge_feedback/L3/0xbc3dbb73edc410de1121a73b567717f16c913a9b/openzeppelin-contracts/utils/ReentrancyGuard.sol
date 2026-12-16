// SPDX-License-Identifier: MIT

abstract contract ReentrancyGuard {
    uint64 private constant _NOT_ENTERED = 1;
    uint64 private constant _ENTERED = 2;

    uint64 private _status;

    constructor () {
        _status = _NOT_ENTERED;
    }

    modifier nonReentrant() {
        require(_status != _ENTERED);

        _status = _ENTERED;

        _;

        _status = _NOT_ENTERED;
    }
}