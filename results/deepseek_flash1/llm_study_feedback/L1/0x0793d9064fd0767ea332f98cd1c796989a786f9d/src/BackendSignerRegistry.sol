// SPDX-License-Identifier: MIT
pragma solidity ^0.8.27;

/// @title BackendSignerRegistry
/// @notice Stores the address of the backend signer used by BurnerDelegate to validate mint intents.
///         The owner can rotate the signer at any time.
contract BackendSignerRegistry {
    address public owner;
    address public backendSigner;

    event BackendSignerUpdated(address indexed oldSigner, address indexed newSigner);
    event OwnershipTransferred(address indexed previousOwner, address indexed newOwner);

    modifier onlyOwner() {
        require(msg.sender == owner, "Not owner");
        _;
    }

    constructor(address initialSigner, address initialOwner) {
        require(initialSigner != address(0), "Invalid signer");
        require(initialOwner != address(0), "Invalid owner");
        owner = initialOwner;
        backendSigner = initialSigner;
    }

    /// @notice Transfers ownership of the contract to a new account.
    function transferOwnership(address newOwner) external onlyOwner {
        require(newOwner != address(0), "Invalid owner");
        emit OwnershipTransferred(owner, newOwner);
        owner = newOwner;
    }

    /// @notice Renounces ownership of the contract.
    function renounceOwnership() external onlyOwner {
        emit OwnershipTransferred(owner, address(0));
        owner = address(0);
    }

    /// @notice Rotates the backend signer. Only callable by owner.
    function setBackendSigner(address newSigner) external onlyOwner {
        require(newSigner != address(0), "Invalid signer");
        emit BackendSignerUpdated(backendSigner, newSigner);
        backendSigner = newSigner;
    }
}