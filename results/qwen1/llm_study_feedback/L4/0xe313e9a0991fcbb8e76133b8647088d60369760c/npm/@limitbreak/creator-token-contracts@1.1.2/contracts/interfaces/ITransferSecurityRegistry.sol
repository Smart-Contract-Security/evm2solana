// SPDX-License-Identifier: MIT
pragma solidity ^0.8.4;

enum AllowlistTypes { OperatorWhitelist, PermittedContractReceiverAllowlist }

enum TransferSecurityLevels { Zero, One, Two, Three, Four, Five, Six }

struct CollectionSecurityPolicy {
    TransferSecurityLevels transferSecurityLevel;
    uint120 operatorWhitelistId;
    uint120 permittedContractReceiverAllowlistId;
}

@program_id("TransSecReg11111111111111111111111111111111")
contract ITransferSecurityRegistry {
    event AddedToAllowlist(AllowlistTypes indexed kind, uint256 indexed id, address indexed account);
    event CreatedAllowlist(AllowlistTypes indexed kind, uint256 indexed id, string name);
    event ReassignedAllowlistOwnership(AllowlistTypes indexed kind, uint256 indexed id, address indexed newOwner);
    event RemovedFromAllowlist(AllowlistTypes indexed kind, uint256 indexed id, address indexed account);
    event SetAllowlist(AllowlistTypes indexed kind, address indexed collection, uint120 indexed id);
    event SetTransferSecurityLevel(address indexed collection, TransferSecurityLevels level);

    function createOperatorWhitelist(string calldata name) external virtual returns (uint120) { revert(); }
    function createPermittedContractReceiverAllowlist(string calldata name) external virtual returns (uint120) { revert(); }
    function reassignOwnershipOfOperatorWhitelist(uint120 id, address newOwner) external virtual { revert(); }
    function reassignOwnershipOfPermittedContractReceiverAllowlist(uint120 id, address newOwner) external virtual { revert(); }
    function renounceOwnershipOfOperatorWhitelist(uint120 id) external virtual { revert(); }
    function renounceOwnershipOfPermittedContractReceiverAllowlist(uint120 id) external virtual { revert(); }
    function setTransferSecurityLevelOfCollection(address collection, TransferSecurityLevels level) external virtual { revert(); }
    function setOperatorWhitelistOfCollection(address collection, uint120 id) external virtual { revert(); }
    function setPermittedContractReceiverAllowlistOfCollection(address collection, uint120 id) external virtual { revert(); }
    function addOperatorToWhitelist(uint120 id, address operator) external virtual { revert(); }
    function addPermittedContractReceiverToAllowlist(uint120 id, address receiver) external virtual { revert(); }
    function removeOperatorFromWhitelist(uint120 id, address operator) external virtual { revert(); }
    function removePermittedContractReceiverFromAllowlist(uint120 id, address receiver) external virtual { revert(); }
    function getCollectionSecurityPolicy(address collection) external view virtual returns (CollectionSecurityPolicy memory) { revert(); }
    function getWhitelistedOperators(uint120 id) external view virtual returns (address[] memory) { revert(); }
    function getPermittedContractReceivers(uint120 id) external view virtual returns (address[] memory) { revert(); }
    function isOperatorWhitelisted(uint120 id, address operator) external view virtual returns (bool) { revert(); }
    function isContractReceiverPermitted(uint120 id, address receiver) external view virtual returns (bool) { revert(); }
}