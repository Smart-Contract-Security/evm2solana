// SPDX-License-Identifier: MIT
pragma solidity ^0.8.23;

import "solana";

/**
 * @title Base contract that provides ownership control
 * @author Origin Protocol Inc
 */
contract Ownable {
    /// @notice The slot used to store the owner of the contract.
    /// This is also used as the proxy admin.
    /// keccak256("eip1967.proxy.admin") - 1 per EIP 1967
    bytes32 internal constant OWNER_SLOT = 0xb53127684a568b3173ae13b9f8a6016e243e63b6e8ee1178d6a717850b5d6103;

    event AdminChanged(address previousAdmin, address newAdmin);

    constructor() {
        _setOwner(tx.accounts.dataAccount.key);
    }

    /// @notice The contract owner and proxy admin.
    function owner() public view returns (address) {
        return _owner();
    }

    /// @notice Set the owner and proxy admin of the contract.
    /// @param newOwner The address of the new owner.
    function setOwner(address newOwner) external onlyOwner {
        _setOwner(newOwner);
    }

    function _owner() internal view returns (address ownerOut) {
        // In Solana, we use a storage account to persist state
        // The owner is stored in the first 32 bytes of the data account
        bytes memory data = tx.accounts.dataAccount.data;
        if (data.length >= 32) {
            bytes memory ownerBytes = new bytes(32);
            for (uint256 i = 0; i < 32; i++) {
                ownerBytes[i] = data[i];
            }
            ownerOut = address(bytes20(ownerBytes));
        }
    }

    function _setOwner(address newOwner) internal {
        emit AdminChanged(_owner(), newOwner);
        // In Solana, we store the owner in the first 32 bytes of the data account
        bytes memory data = abi.encodePacked(newOwner);
        tx.accounts.dataAccount.data = data;
    }

    function _onlyOwner() internal view {
        require(tx.accounts.dataAccount.key == _owner(), "ARM: Only owner can call this function.");
    }

    modifier onlyOwner() {
        _onlyOwner();
        _;
    }
}