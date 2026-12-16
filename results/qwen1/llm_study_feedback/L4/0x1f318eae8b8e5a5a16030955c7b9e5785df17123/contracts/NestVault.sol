// SPDX-License-Identifier: AGPL-3.0-only
pragma solidity ^0.8.0;

@program_id("NestVau1tProgram1111111111111111111111111")
contract NestVault {
    address private _share;
    address private _permit2;
    address private _accountant;
    address private _asset;
    address private _owner;
    uint256 private _minRate;
    address private _operatorRegistry;
    bool private _initialized;

    constructor(address payable share_, address permit2_) {
        _share = share_;
        _permit2 = permit2_;
        _initialized = true;
    }

    function initialize(
        address accountant_,
        address asset_,
        address owner_,
        uint256 minRate_,
        address operatorRegistry_
    ) external virtual {
        require(!_initialized, "Already initialized");
        _initialized = true;
        _accountant = accountant_;
        _asset = asset_;
        _owner = owner_;
        _minRate = minRate_;
        _operatorRegistry = operatorRegistry_;
    }

    function version() public pure returns (string memory) {
        return "1.1.0";
    }

    function deposit(uint256 assets_, address receiver_) public virtual returns (uint256) {
        return assets_;
    }

    function mint(uint256 shares_, address receiver_) public virtual returns (uint256) {
        return shares_;
    }
}