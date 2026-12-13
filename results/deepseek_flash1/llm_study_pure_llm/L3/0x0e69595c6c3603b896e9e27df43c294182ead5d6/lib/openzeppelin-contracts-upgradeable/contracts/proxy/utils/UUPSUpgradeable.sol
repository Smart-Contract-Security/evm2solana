// SPDX-License-Identifier: MIT

pragma solidity ^0.8.22;

import {UUPSUpgradeable} from "@openzeppelin/contracts/proxy/utils/UUPSUpgradeable.sol";

contract UUPSUpgradeableSolana is UUPSUpgradeable {
    // Solang requires explicit storage layout for Solana
    // The UUPSUpgradeable contract uses an internal storage slot for the implementation address
    // We need to redeclare the storage layout explicitly for Solana compatibility
    
    // Storage slot for the implementation address (same as OpenZeppelin's ERC1967 slot)
    bytes32 private constant _IMPLEMENTATION_SLOT = 0x360894a13ba1a3210667c828492db98dca3e2076cc3735a920a3ca505d382bbc;
    
    // Storage slot for the admin address (same as OpenZeppelin's ERC1967 slot)
    bytes32 private constant _ADMIN_SLOT = 0xb53127684a568b3173ae13b9f8a6016e243e63b6e8ee1178d6a717850b5d6103;
    
    // Storage slot for the beacon address (same as OpenZeppelin's ERC1967 slot)
    bytes32 private constant _BEACON_SLOT = 0xa3f0ad74e5423aebfd80d3ef4346578335a9a72aeaee59ff6cb3582b35133d50;
    
    // Solang requires explicit storage variables for Solana
    // We'll use a mapping to simulate the storage slots
    mapping(bytes32 => bytes32) private _slots;
    
    // Override the internal functions to work with Solana storage
    function _getImplementation() internal view override returns (address) {
        return address(uint160(uint256(_slots[_IMPLEMENTATION_SLOT])));
    }
    
    function _setImplementation(address newImplementation) internal override {
        _slots[_IMPLEMENTATION_SLOT] = bytes32(uint256(uint160(newImplementation)));
    }
    
    function _getAdmin() internal view override returns (address) {
        return address(uint160(uint256(_slots[_ADMIN_SLOT])));
    }
    
    function _setAdmin(address newAdmin) internal override {
        _slots[_ADMIN_SLOT] = bytes32(uint256(uint160(newAdmin)));
    }
    
    function _getBeacon() internal view override returns (address) {
        return address(uint160(uint256(_slots[_BEACON_SLOT])));
    }
    
    function _setBeacon(address newBeacon) internal override {
        _slots[_BEACON_SLOT] = bytes32(uint256(uint160(newBeacon)));
    }
    
    // Override the upgrade function to work with Solana
    function upgradeTo(address newImplementation) external override onlyProxy {
        _authorizeUpgrade(newImplementation);
        _setImplementation(newImplementation);
    }
    
    function upgradeToAndCall(address newImplementation, bytes memory data) external payable override onlyProxy {
        _authorizeUpgrade(newImplementation);
        _setImplementation(newImplementation);
        if (data.length > 0) {
            (bool success, ) = newImplementation.delegatecall(data);
            require(success, "Upgrade failed");
        }
    }
    
    // Override the admin functions
    function changeAdmin(address newAdmin) external override onlyAdmin {
        _setAdmin(newAdmin);
    }
    
    function admin() external view override returns (address) {
        return _getAdmin();
    }
    
    function implementation() external view override returns (address) {
        return _getImplementation();
    }
    
    // Override the beacon functions
    function upgradeBeaconTo(address newBeacon) external override onlyAdmin {
        _setBeacon(newBeacon);
    }
    
    function beacon() external view override returns (address) {
        return _getBeacon();
    }
    
    // Override the authorization function - this should be overridden by the inheriting contract
    function _authorizeUpgrade(address newImplementation) internal virtual override {
        // Default implementation - should be overridden
        require(msg.sender == _getAdmin(), "Unauthorized");
    }
    
    // Override the proxy check
    function _proxy() internal view override returns (bool) {
        return true;
    }
    
    // Solang requires a constructor for Solana
    constructor() {
        // Initialize the admin to the deployer
        _setAdmin(msg.sender);
    }
    
    // Solang requires explicit receive function for Solana
    receive() external payable {}
    
    // Solang requires explicit fallback function for Solana
    fallback() external payable {
        // Delegatecall to the implementation
        address impl = _getImplementation();
        require(impl != address(0), "Implementation not set");
        
        // Copy calldata to memory
        bytes memory data = msg.data;
        
        // Delegatecall
        (bool success, bytes memory result) = impl.delegatecall(data);
        
        // Return the result
        if (success) {
            assembly {
                return(add(result, 32), mload(result))
            }
        } else {
            assembly {
                revert(add(result, 32), mload(result))
            }
        }
    }
}