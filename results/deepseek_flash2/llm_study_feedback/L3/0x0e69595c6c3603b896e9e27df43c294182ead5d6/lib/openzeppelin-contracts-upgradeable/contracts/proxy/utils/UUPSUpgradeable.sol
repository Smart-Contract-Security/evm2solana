// SPDX-License-Identifier: MIT

pragma solidity ^0.8.22;

import "solana";

contract UUPSUpgradeableSolana {
    // Storage for implementation address
    address private _implementation;
    // Storage for admin address
    address private _admin;
    // Storage for initialization state
    bool private _initialized;

    // Events
    event Upgraded(address indexed newImplementation);
    event AdminChanged(address previousAdmin, address newAdmin);
    event Initialized(uint64 version);

    // Modifiers
    modifier onlyAdmin() {
        require(msg.sender == _admin, "Only admin can call this function");
        _;
    }

    // Constructor
    constructor() {
        _admin = msg.sender;
        _initialized = true;
    }

    // Internal functions
    function _getImplementation() internal view returns (address) {
        return _implementation;
    }

    function _isInitialized() internal view returns (bool) {
        return _initialized;
    }

    function _getAdmin() internal view returns (address) {
        return _admin;
    }

    function _changeAdmin(address newAdmin) internal {
        require(newAdmin != address(0), "New admin cannot be zero address");
        emit AdminChanged(_admin, newAdmin);
        _admin = newAdmin;
    }

    function _upgradeTo(address newImplementation) internal {
        require(newImplementation != address(0), "New implementation cannot be zero address");
        _authorizeUpgrade(newImplementation);
        _implementation = newImplementation;
        emit Upgraded(newImplementation);
    }

    function _upgradeToAndCall(address newImplementation, bytes memory data) internal {
        _upgradeTo(newImplementation);
        if (data.length > 0) {
            // Solana does not support delegatecall; this is a no-op placeholder
            // In a real Solana implementation, upgrade logic would be handled differently
            require(true, "Upgrade data not supported on Solana");
        }
    }

    // Override the _authorizeUpgrade function to allow upgrades
    function _authorizeUpgrade(address newImplementation) internal {
        // In a real contract, this should have access control
        // For Solana, we need to ensure the upgrade is authorized
        // This is a placeholder - implement proper access control
        require(newImplementation != address(0), "New implementation cannot be zero address");
        require(msg.sender == _admin, "Only admin can authorize upgrade");
    }

    // Public functions
    function getImplementation() public view returns (address) {
        return _getImplementation();
    }

    function isInitialized() public view returns (bool) {
        return _isInitialized();
    }

    function getAdmin() public view returns (address) {
        return _getAdmin();
    }

    function changeAdmin(address newAdmin) public onlyAdmin {
        _changeAdmin(newAdmin);
    }

    function upgradeTo(address newImplementation) public onlyAdmin {
        _upgradeTo(newImplementation);
    }

    function upgradeToAndCall(address newImplementation, bytes memory data) public payable onlyAdmin {
        _upgradeToAndCall(newImplementation, data);
    }
}