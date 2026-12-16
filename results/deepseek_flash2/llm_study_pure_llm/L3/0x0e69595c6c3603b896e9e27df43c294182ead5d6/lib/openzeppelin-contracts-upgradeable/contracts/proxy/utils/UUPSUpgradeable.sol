// SPDX-License-Identifier: MIT

pragma solidity ^0.8.22;

import {UUPSUpgradeable} from "@openzeppelin/contracts/proxy/utils/UUPSUpgradeable.sol";

contract UUPSUpgradeableSolana is UUPSUpgradeable {
    // Solang requires an explicit constructor for Solana compatibility
    constructor() {
        // Initialize the upgradeable contract
        __UUPSUpgradeable_init();
    }

    // Override the _authorizeUpgrade function to allow upgrades
    function _authorizeUpgrade(address newImplementation) internal override {
        // In Solana, there's no owner by default; this can be customized
        // For simplicity, allow any upgrade (or add access control as needed)
        // This is a placeholder; in production, add proper access control
        require(newImplementation != address(0), "New implementation cannot be zero address");
    }

    // Solang/Solana compatibility: expose the upgrade function
    function upgradeTo(address newImplementation) external {
        _authorizeUpgrade(newImplementation);
        _upgradeTo(newImplementation);
    }

    // Solang/Solana compatibility: expose the upgradeAndCall function
    function upgradeToAndCall(address newImplementation, bytes memory data) external payable {
        _authorizeUpgrade(newImplementation);
        _upgradeToAndCall(newImplementation, data);
    }
}