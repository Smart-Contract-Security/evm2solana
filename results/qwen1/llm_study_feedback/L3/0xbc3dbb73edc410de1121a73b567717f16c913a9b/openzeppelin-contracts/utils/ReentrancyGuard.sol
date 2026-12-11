// SPDX-License-Identifier: MIT

pragma solidity ^0.8.0;

@program_id("ReentrancyGuard1111111111111111111111111")
abstract contract ReentrancyGuard {
    uint256 private constant _NOT_ENTERED = 1;
    uint256 private constant _ENTERED = 2;

    @payer(payer)
    constructor(address payer) {
        _status = _NOT_ENTERED;
    }

    uint256 private _status;

    modifier nonReentrant() {
        require(_status != _ENTERED, "ReentrancyGuard: reentrant call");
        _status = _ENTERED;
        _;
        _status = _NOT_ENTERED;
    }
}