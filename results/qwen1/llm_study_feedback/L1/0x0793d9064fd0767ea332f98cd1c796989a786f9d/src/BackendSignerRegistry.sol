// SPDX-License-Identifier: MIT
pragma solidity ^0.8.27;

/// @title BackendSignerRegistry
/// @notice Stores the address of the backend signer used by BurnerDelegate to validate mint intents.
///         The owner can rotate the signer at any time.
@program_id("BckndSgnrRgstry11111111111111111111")
contract BackendSignerRegistry {
    address public backendSigner;

    address private _owner;

    event BackendSignerUpdated(address indexed oldSigner, address indexed newSigner);
    event OwnershipTransferred(address indexed previousOwner, address indexed newOwner);

    modifier onlyOwner() {
        require(tx.accounts[0].key == _owner);
        _;
    }

    @payer(payer)
    constructor(address initialSigner, address initialOwner) {
        require(initialSigner != address(0));
        require(initialOwner != address(0));
        backendSigner = initialSigner;
        _owner = initialOwner;
        emit OwnershipTransferred(address(0), initialOwner);
    }

    function owner() public view returns (address) {
        return _owner;
    }

    /// @notice Rotates the backend signer. Only callable by owner.
    function setBackendSigner(address newSigner) external onlyOwner {
        require(newSigner != address(0));
        emit BackendSignerUpdated(backendSigner, newSigner);
        backendSigner = newSigner;
    }
}