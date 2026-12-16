// SPDX-License-Identifier: MIT
pragma solidity ^0.8.23;

/**
 * @title Base contract that provides ownership control
 * @author Origin Protocol Inc
 */
@program_id("11111111111111111111111111111111")
contract Ownable {
    address private _ownerAddress;

    event AdminChanged(address previousAdmin, address newAdmin);

    constructor() {
        _setOwner(msg.sender);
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
        return _ownerAddress;
    }

    function _setOwner(address newOwner) internal {
        emit AdminChanged(_owner(), newOwner);
        _ownerAddress = newOwner;
    }

    function _onlyOwner() internal view {
        require(msg.sender == _owner(), "ARM: Only owner can call this function.");
    }

    modifier onlyOwner() {
        _onlyOwner();
        _;
    }
}