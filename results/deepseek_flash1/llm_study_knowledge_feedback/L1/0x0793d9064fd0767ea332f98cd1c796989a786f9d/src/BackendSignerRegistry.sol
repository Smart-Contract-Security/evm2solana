// SPDX-License-Identifier: MIT
pragma solidity ^0.8.27;

import "solana";

/// @title BackendSignerRegistry
/// @notice Stores the address of the backend signer used by BurnerDelegate to validate mint intents.
///         The owner can rotate the signer at any time.
contract BackendSignerRegistry {
    address public owner;
    address public backendSigner;

    event BackendSignerUpdated(address indexed oldSigner, address indexed newSigner);

    modifier onlyOwner() {
        require(tx.accounts.signer.key == owner);
        _;
    }

    constructor(address initialSigner, address initialOwner) {
        require(initialSigner != address(0));
        require(initialOwner != address(0));
        owner = initialOwner;
        backendSigner = initialSigner;
    }

    /// @notice Rotates the backend signer. Only callable by owner.
    function setBackendSigner(address newSigner) external onlyOwner {
        require(newSigner != address(0));
        emit BackendSignerUpdated(backendSigner, newSigner);
        backendSigner = newSigner;
    }
}