// SPDX-License-Identifier: MIT
pragma solidity ^0.8.4;

import "../access/OwnablePermissions.sol";
import "../interfaces/ICreatorToken.sol";
import "../interfaces/ICreatorTokenTransferValidator.sol";
import "@openzeppelin/contracts/interfaces/IERC165.sol";

abstract contract CreatorTokenBase is OwnablePermissions, ICreatorToken {
    
    address public constant DEFAULT_TRANSFER_VALIDATOR = address(0);
    TransferSecurityLevels public constant DEFAULT_TRANSFER_SECURITY_LEVEL = TransferSecurityLevels.One;
    uint120 public constant DEFAULT_OPERATOR_WHITELIST_ID = uint120(1);

    address private transferValidator;

    function setToDefaultSecurityPolicy() public virtual {
        _requireCallerIsContractOwner();
        setTransferValidator(DEFAULT_TRANSFER_VALIDATOR);
    }

    function setToCustomValidatorAndSecurityPolicy(
        address validator, 
        TransferSecurityLevels level, 
        uint120 operatorWhitelistId, 
        uint120 permittedContractReceiversAllowlistId) public {
        _requireCallerIsContractOwner();

        setTransferValidator(validator);
    }

    function setToCustomSecurityPolicy(
        TransferSecurityLevels level, 
        uint120 operatorWhitelistId, 
        uint120 permittedContractReceiversAllowlistId) public {
        _requireCallerIsContractOwner();

        address validator = getTransferValidator();
        if (validator == address(0)) {
            revert("CreatorTokenBase__SetTransferValidatorFirst");
        }
    }

    function setTransferValidator(address transferValidator_) public {
        _requireCallerIsContractOwner();

        emit TransferValidatorUpdated(transferValidator, transferValidator_);

        transferValidator = transferValidator_;
    }

    function getTransferValidator() public view override returns (address) {
        return transferValidator;
    }

    function getSecurityPolicy() public view override returns (CollectionSecurityPolicy memory) {
        return CollectionSecurityPolicy({
            transferSecurityLevel: TransferSecurityLevels.Zero,
            operatorWhitelistId: 0,
            permittedContractReceiversId: 0
        });
    }

    function getWhitelistedOperators() public view override returns (address[] memory) {
        return new address[](0);
    }

    function getPermittedContractReceivers() public view override returns (address[] memory) {
        return new address[](0);
    }

    function isOperatorWhitelisted(address operator) public view override returns (bool) {
        return false;
    }

    function isContractReceiverPermitted(address receiver) public view override returns (bool) {
        return false;
    }

    function isTransferAllowed(address caller, address from, address to) public view override returns (bool) {
        return true;
    }

    function _preValidateTransfer(
        address caller, 
        address from, 
        address to, 
        uint256 /*tokenId*/, 
        uint256 /*value*/) internal virtual {
    }
}