// SPDX-License-Identifier: MIT

/// @title BackendSignerRegistry
/// @notice Stores the address of the backend signer used by BurnerDelegate to validate mint intents.
///         The owner can rotate the signer at any time.
contract BackendSignerRegistry {
    address public owner;
    address public backendSigner;

    event BackendSignerUpdated(address indexed oldSigner, address indexed newSigner);

    modifier onlyOwner() {
        require(msg.sender == owner, "Only owner can call this function");
        _;
    }

    constructor(address initialSigner, address initialOwner) {
        require(initialSigner != address(0), "Initial signer cannot be zero address");
        require(initialOwner != address(0), "Initial owner cannot be zero address");
        owner = initialOwner;
        backendSigner = initialSigner;
    }

    /// @notice Rotates the backend signer. Only callable by owner.
    function setBackendSigner(address newSigner) external onlyOwner {
        require(newSigner != address(0), "New signer cannot be zero address");
        emit BackendSignerUpdated(backendSigner, newSigner);
        backendSigner = newSigner;
    }
}