// SPDX-License-Identifier: MIT
pragma solidity ^0.8.23;

import "solana";

/**
 * @title Base contract that provides ownership and operational control
 * @author Origin Protocol Inc
 */
contract OwnableOperable {
    /// @notice The account that can request and claim withdrawals.
    address public operator;

    /// @notice The owner of the contract.
    address private _owner;

    uint256[49] private _gap;

    event OperatorChanged(address newAdmin);
    event OwnershipTransferred(address indexed previousOwner, address indexed newOwner);

    function _initOwnableOperable(address _operator) internal {
        _setOperator(_operator);
    }

    /// @notice Set the account that can request and claim withdrawals.
    /// @param newOperator The address of the new operator.
    function setOperator(address newOperator) external onlyOwner {
        _setOperator(newOperator);
    }

    function _setOperator(address newOperator) internal {
        operator = newOperator;

        emit OperatorChanged(newOperator);
    }

    modifier onlyOperatorOrOwner() {
        require(
            tx.accounts.operator.key == operator || tx.accounts.owner.key == _owner
        );
        _;
    }

    modifier onlyOwner() {
        require(tx.accounts.owner.key == _owner);
        _;
    }

    function owner() public view returns (address) {
        return _owner;
    }

    function transferOwnership(address newOwner) public onlyOwner {
        require(newOwner != address(0));
        emit OwnershipTransferred(_owner, newOwner);
        _owner = newOwner;
    }

    function renounceOwnership() public onlyOwner {
        emit OwnershipTransferred(_owner, address(0));
        _owner = address(0);
    }
}