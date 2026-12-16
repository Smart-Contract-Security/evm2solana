// SPDX-License-Identifier: AGPL-3.0-only
pragma solidity ^0.8.0;

@program_id("NestVau1tProgram1111111111111111111111111111111")
contract NestVault {
    address private share;
    address private permit2Addr;
    address private accountant;
    address private asset;
    address private owner;
    uint256 private minRate;
    address private operatorRegistry;
    bool private initialized;

    constructor(address payable _share, address _permit2) {
        share = _share;
        permit2Addr = _permit2;
        initialized = false;
    }

    function initialize(
        address _accountant,
        address _asset,
        address _owner,
        uint256 _minRate,
        address _operatorRegistry
    ) external virtual {
        require(!initialized, "Already initialized");
        accountant = _accountant;
        asset = _asset;
        owner = _owner;
        minRate = _minRate;
        operatorRegistry = _operatorRegistry;
        initialized = true;
    }

    function version() public pure returns (string memory) {
        return "1.1.0";
    }

    function deposit(uint256 _assets, address _receiver) public virtual returns (uint256) {
        return _assets;
    }

    function mint(uint256 _shares, address _receiver) public virtual returns (uint256) {
        return _shares;
    }
}