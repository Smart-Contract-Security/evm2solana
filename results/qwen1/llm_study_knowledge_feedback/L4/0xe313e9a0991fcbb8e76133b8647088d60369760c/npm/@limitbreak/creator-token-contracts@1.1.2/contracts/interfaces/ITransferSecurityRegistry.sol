// SPDX-License-Identifier: MIT

enum AllowlistTypes {
    OperatorWhitelist,
    PermittedContractReceiverAllowlist
}

enum TransferSecurityLevels {
    None,
    Recommended,
    Enforced
}

struct CollectionSecurityPolicy {
    TransferSecurityLevels level;
    uint120 operatorWhitelistId;
    uint120 permittedContractReceiverAllowlistId;
}

interface ITransferSecurityRegistry {
    event AddedToAllowlist(AllowlistTypes kind, uint64 id, address account);
    event CreatedAllowlist(AllowlistTypes kind, uint64 id, string name);
    event ReassignedAllowlistOwnership(AllowlistTypes kind, uint64 id, address newOwner);
    event RemovedFromAllowlist(AllowlistTypes kind, uint64 id, address account);
    event SetAllowlist(AllowlistTypes kind, address collection, uint120 id);
    event SetTransferSecurityLevel(address collection, TransferSecurityLevels level);

    function createOperatorWhitelist(string calldata name) external returns (uint120);
    function createPermittedContractReceiverAllowlist(string calldata name) external returns (uint120);
    function reassignOwnershipOfOperatorWhitelist(uint120 id, address newOwner) external;
    function reassignOwnershipOfPermittedContractReceiverAllowlist(uint120 id, address newOwner) external;
    function renounceOwnershipOfOperatorWhitelist(uint120 id) external;
    function renounceOwnershipOfPermittedContractReceiverAllowlist(uint120 id) external;
    function setTransferSecurityLevelOfCollection(address collection, TransferSecurityLevels level) external;
    function setOperatorWhitelistOfCollection(address collection, uint120 id) external;
    function setPermittedContractReceiverAllowlistOfCollection(address collection, uint120 id) external;
    function addOperatorToWhitelist(uint120 id, address operator) external;
    function addPermittedContractReceiverToAllowlist(uint120 id, address receiver) external;
    function removeOperatorFromWhitelist(uint120 id, address operator) external;
    function removePermittedContractReceiverFromAllowlist(uint120 id, address receiver) external;
    function getCollectionSecurityPolicy(address collection) external view returns (CollectionSecurityPolicy memory);
    function getWhitelistedOperators(uint120 id) external view returns (address[] memory);
    function getPermittedContractReceivers(uint120 id) external view returns (address[] memory);
    function isOperatorWhitelisted(uint120 id, address operator) external view returns (bool);
    function isContractReceiverPermitted(uint120 id, address receiver) external view returns (bool);
}