// SPDX-License-Identifier: MIT
pragma solidity ^0.8.4;

import "../access/OwnablePermissions.sol";
import "../interfaces/ICreatorToken.sol";
import "../interfaces/ICreatorTokenTransferValidator.sol";
import "../utils/TransferValidation.sol";
import "@openzeppelin/contracts/interfaces/IERC165.sol";

/**
 * @title CreatorTokenBase
 * @author Limit Break, Inc.
 * @notice CreatorTokenBase is an abstract contract that provides basic functionality for managing token 
 * transfer policies through an implementation of ICreatorTokenTransferValidator. This contract is intended to be used
 * as a base for creator-specific token contracts, enabling customizable transfer restrictions and security policies.
 *
 * <h4>Features:</h4>
 * <ul>Ownable: This contract can have an owner who can set and update the transfer validator.</ul>
 * <ul>TransferValidation: Implements the basic token transfer validation interface.</ul>
 * <ul>ICreatorToken: Implements the interface for creator tokens, providing view functions for token security policies.</ul>
 *
 * <h4>Benefits:</h4>
 * <ul>Provides a flexible and modular way to implement custom token transfer restrictions and security policies.</ul>
 * <ul>Allows creators to enforce policies such as whitelisted operators and permitted contract receivers.</ul>
 * <ul>Can be easily integrated into other token contracts as a base contract.</ul>
 *
 * <h4>Intended Usage:</h4>
 * <ul>Use as a base contract for creator token implementations that require advanced transfer restrictions and 
 *   security policies.</ul>
 * <ul>Set and update the ICreatorTokenTransferValidator implementation contract to enforce desired policies for the 
 *   creator token.</ul>
 */
abstract contract CreatorTokenBase is OwnablePermissions, TransferValidation, ICreatorToken {
    
    error CreatorTokenBase__InvalidTransferValidatorContract();
    error CreatorTokenBase__SetTransferValidatorFirst();

    address public constant DEFAULT_TRANSFER_VALIDATOR = address(0);
    uint8 public constant DEFAULT_TRANSFER_SECURITY_LEVEL = 1;
    uint120 public constant DEFAULT_OPERATOR_WHITELIST_ID = uint120(1);

    address private transferValidator;

    /**
     * @notice Allows the contract owner to set the transfer validator to the official validator contract
     *         and set the security policy to the recommended default settings.
     * @dev    May be overridden to change the default behavior of an individual collection.
     */
    function setToDefaultSecurityPolicy() public virtual {
        _requireCallerIsContractOwner();
        setTransferValidator(DEFAULT_TRANSFER_VALIDATOR);
        _callSetTransferSecurityLevelOfCollection(DEFAULT_TRANSFER_VALIDATOR, address(this), DEFAULT_TRANSFER_SECURITY_LEVEL);
        _callSetOperatorWhitelistOfCollection(DEFAULT_TRANSFER_VALIDATOR, address(this), DEFAULT_OPERATOR_WHITELIST_ID);
    }

    /**
     * @notice Allows the contract owner to set the transfer validator to a custom validator contract
     *         and set the security policy to their own custom settings.
     */
    function setToCustomValidatorAndSecurityPolicy(
        address validator, 
        uint8 level, 
        uint120 operatorWhitelistId, 
        uint120 permittedContractReceiversAllowlistId) public {
        _requireCallerIsContractOwner();

        setTransferValidator(validator);

        _callSetTransferSecurityLevelOfCollection(validator, address(this), level);
        _callSetOperatorWhitelistOfCollection(validator, address(this), operatorWhitelistId);
        _callSetPermittedContractReceiverAllowlistOfCollection(validator, address(this), permittedContractReceiversAllowlistId);
    }

    /**
     * @notice Allows the contract owner to set the security policy to their own custom settings.
     * @dev    Reverts if the transfer validator has not been set.
     */
    function setToCustomSecurityPolicy(
        uint8 level, 
        uint120 operatorWhitelistId, 
        uint120 permittedContractReceiversAllowlistId) public {
        _requireCallerIsContractOwner();

        address validator = getTransferValidator();
        if (validator == address(0)) {
            revert CreatorTokenBase__SetTransferValidatorFirst();
        }

        _callSetTransferSecurityLevelOfCollection(validator, address(this), level);
        _callSetOperatorWhitelistOfCollection(validator, address(this), operatorWhitelistId);
        _callSetPermittedContractReceiverAllowlistOfCollection(validator, address(this), permittedContractReceiversAllowlistId);
    }

    /**
     * @notice Sets the transfer validator for the token contract.
     *
     * @dev    Throws when provided validator contract is not the zero address and doesn't support 
     *         the ICreatorTokenTransferValidator interface. 
     * @dev    Throws when the caller is not the contract owner.
     *
     * @dev    <h4>Postconditions:</h4>
     *         1. The transferValidator address is updated.
     *         2. The `TransferValidatorUpdated` event is emitted.
     *
     * @param transferValidator_ The address of the transfer validator contract.
     */
    function setTransferValidator(address transferValidator_) public {
        _requireCallerIsContractOwner();

        bool isValidTransferValidator = false;

        if(transferValidator_ != address(0)) {
            (bool success, bytes memory data) = transferValidator_.staticcall(
                abi.encodeWithSelector(IERC165.supportsInterface.selector, type(ICreatorTokenTransferValidator).interfaceId)
            );
            if (success && data.length >= 32) {
                isValidTransferValidator = abi.decode(data, (bool));
            }
        }

        if(transferValidator_ != address(0) && !isValidTransferValidator) {
            revert CreatorTokenBase__InvalidTransferValidatorContract();
        }

        emit TransferValidatorUpdated(transferValidator, transferValidator_);

        transferValidator = transferValidator_;
    }

    /**
     * @notice Returns the transfer validator contract address for this token contract.
     */
    function getTransferValidator() public view override returns (address) {
        return transferValidator;
    }

    /**
     * @notice Returns the security policy for this token contract, which includes:
     *         Transfer security level, operator whitelist id, permitted contract receiver allowlist id.
     */
    function getSecurityPolicy() public view override returns (CollectionSecurityPolicy memory) {
        if (transferValidator != address(0)) {
            return _callGetCollectionSecurityPolicy(transferValidator, address(this));
        }

        return CollectionSecurityPolicy({
            transferSecurityLevel: 0,
            operatorWhitelistId: 0,
            permittedContractReceiversId: 0
        });
    }

    /**
     * @notice Returns the list of all whitelisted operators for this token contract.
     * @dev    This can be an expensive call and should only be used in view-only functions.
     */
    function getWhitelistedOperators() public view override returns (address[] memory) {
        if (transferValidator != address(0)) {
            CollectionSecurityPolicy memory policy = _callGetCollectionSecurityPolicy(transferValidator, address(this));
            return _callGetWhitelistedOperators(transferValidator, policy.operatorWhitelistId);
        }

        return new address[](0);
    }

    /**
     * @notice Returns the list of permitted contract receivers for this token contract.
     * @dev    This can be an expensive call and should only be used in view-only functions.
     */
    function getPermittedContractReceivers() public view override returns (address[] memory) {
        if (transferValidator != address(0)) {
            CollectionSecurityPolicy memory policy = _callGetCollectionSecurityPolicy(transferValidator, address(this));
            return _callGetPermittedContractReceivers(transferValidator, policy.permittedContractReceiversId);
        }

        return new address[](0);
    }

    /**
     * @notice Checks if an operator is whitelisted for this token contract.
     * @param operator The address of the operator to check.
     */
    function isOperatorWhitelisted(address operator) public view override returns (bool) {
        if (transferValidator != address(0)) {
            CollectionSecurityPolicy memory policy = _callGetCollectionSecurityPolicy(transferValidator, address(this));
            return _callIsOperatorWhitelisted(transferValidator, policy.operatorWhitelistId, operator);
        }

        return false;
    }

    /**
     * @notice Checks if a contract receiver is permitted for this token contract.
     * @param receiver The address of the receiver to check.
     */
    function isContractReceiverPermitted(address receiver) public view override returns (bool) {
        if (transferValidator != address(0)) {
            CollectionSecurityPolicy memory policy = _callGetCollectionSecurityPolicy(transferValidator, address(this));
            return _callIsContractReceiverPermitted(transferValidator, policy.permittedContractReceiversId, receiver);
        }

        return false;
    }

    /**
     * @notice Determines if a transfer is allowed based on the token contract's security policy.  Use this function
     *         to simulate whether or not a transfer made by the specified `caller` from the `from` address to the `to`
     *         address would be allowed by this token's security policy.
     *
     * @notice This function only checks the security policy restrictions and does not check whether token ownership
     *         or approvals are in place. 
     *
     * @param caller The address of the simulated caller.
     * @param from   The address of the sender.
     * @param to     The address of the receiver.
     * @return       True if the transfer is allowed, false otherwise.
     */
    function isTransferAllowed(address caller, address from, address to) public view override returns (bool) {
        if (transferValidator != address(0)) {
            (bool success, ) = transferValidator.staticcall(
                abi.encodeWithSignature("applyCollectionTransferPolicy(address,address,address)", caller, from, to)
            );
            return success;
        }
        return true;
    }

    /**
     * @dev Pre-validates a token transfer, reverting if the transfer is not allowed by this token's security policy.
     *      Inheriting contracts are responsible for overriding the _beforeTokenTransfer function, or its equivalent
     *      and calling _validateBeforeTransfer so that checks can be properly applied during token transfers.
     *
     * @dev Throws when the transfer doesn't comply with the collection's transfer policy, if the transferValidator is
     *      set to a non-zero address.
     *
     * @param caller  The address of the caller.
     * @param from    The address of the sender.
     * @param to      The address of the receiver.
     */
    function _preValidateTransfer(
        address caller, 
        address from, 
        address to, 
        uint256 /*tokenId*/, 
        uint256 /*value*/) internal virtual override {
        if (transferValidator != address(0)) {
            (bool success, ) = transferValidator.call(
                abi.encodeWithSignature("applyCollectionTransferPolicy(address,address,address)", caller, from, to)
            );
            if (!success) {
                revert();
            }
        }
    }

    // Internal helper functions for external calls
    function _callSetTransferSecurityLevelOfCollection(address validator, address collection, uint8 level) internal {
        (bool success, ) = validator.call(
            abi.encodeWithSignature("setTransferSecurityLevelOfCollection(address,uint8)", collection, level)
        );
        if (!success) {
            revert();
        }
    }

    function _callSetOperatorWhitelistOfCollection(address validator, address collection, uint120 operatorWhitelistId) internal {
        (bool success, ) = validator.call(
            abi.encodeWithSignature("setOperatorWhitelistOfCollection(address,uint120)", collection, operatorWhitelistId)
        );
        if (!success) {
            revert();
        }
    }

    function _callSetPermittedContractReceiverAllowlistOfCollection(address validator, address collection, uint120 permittedContractReceiversAllowlistId) internal {
        (bool success, ) = validator.call(
            abi.encodeWithSignature("setPermittedContractReceiverAllowlistOfCollection(address,uint120)", collection, permittedContractReceiversAllowlistId)
        );
        if (!success) {
            revert();
        }
    }

    function _callGetCollectionSecurityPolicy(address validator, address collection) internal view returns (CollectionSecurityPolicy memory) {
        (bool success, bytes memory data) = validator.staticcall(
            abi.encodeWithSignature("getCollectionSecurityPolicy(address)", collection)
        );
        if (!success || data.length < 96) {
            revert();
        }
        return abi.decode(data, (CollectionSecurityPolicy));
    }

    function _callGetWhitelistedOperators(address validator, uint120 operatorWhitelistId) internal view returns (address[] memory) {
        (bool success, bytes memory data) = validator.staticcall(
            abi.encodeWithSignature("getWhitelistedOperators(uint120)", operatorWhitelistId)
        );
        if (!success) {
            revert();
        }
        return abi.decode(data, (address[]));
    }

    function _callGetPermittedContractReceivers(address validator, uint120 permittedContractReceiversId) internal view returns (address[] memory) {
        (bool success, bytes memory data) = validator.staticcall(
            abi.encodeWithSignature("getPermittedContractReceivers(uint120)", permittedContractReceiversId)
        );
        if (!success) {
            revert();
        }
        return abi.decode(data, (address[]));
    }

    function _callIsOperatorWhitelisted(address validator, uint120 operatorWhitelistId, address operator) internal view returns (bool) {
        (bool success, bytes memory data) = validator.staticcall(
            abi.encodeWithSignature("isOperatorWhitelisted(uint120,address)", operatorWhitelistId, operator)
        );
        if (!success || data.length < 32) {
            revert();
        }
        return abi.decode(data, (bool));
    }

    function _callIsContractReceiverPermitted(address validator, uint120 permittedContractReceiversId, address receiver) internal view returns (bool) {
        (bool success, bytes memory data) = validator.staticcall(
            abi.encodeWithSignature("isContractReceiverPermitted(uint120,address)", permittedContractReceiversId, receiver)
        );
        if (!success || data.length < 32) {
            revert();
        }
        return abi.decode(data, (bool));
    }
}