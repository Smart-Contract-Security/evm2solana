// SPDX-License-Identifier: MIT
pragma solidity ^0.8.4;

interface IEOARegistry {
    function isVerifiedEOA(address account) external view returns (bool);
}

interface ITransferSecurityRegistry {
    enum TransferSecurityLevel {
        Recommended,
        Moderate,
        Strict
    }

    function getTransferSecurityLevel(address collection) external view returns (TransferSecurityLevel);
    function setTransferSecurityLevel(address collection, TransferSecurityLevel level) external;
    function getTransferValidator(address collection) external view returns (address);
    function setTransferValidator(address collection, address validator) external;
    function getWhitelistedEOA(address collection) external view returns (address[] memory);
    function setWhitelistedEOA(address collection, address[] calldata accounts) external;
    function getWhitelistedOperators(address collection) external view returns (address[] memory);
    function setWhitelistedOperators(address collection, address[] calldata operators) external;
    function getBlacklistedEOA(address collection) external view returns (address[] memory);
    function setBlacklistedEOA(address collection, address[] calldata accounts) external;
    function getBlacklistedOperators(address collection) external view returns (address[] memory);
    function setBlacklistedOperators(address collection, address[] calldata operators) external;
}

interface ITransferValidator {
    function applyCollectionTransferPolicy(address caller, address from, address to) external view;
    function validateTransfer(address caller, address from, address to, uint256 tokenId) external view;
    function validateTransferBatch(address caller, address from, address to, uint256[] calldata tokenIds) external view;
    function beforeTransferRange(address operator, address from, address to, uint256 firstTokenId, uint256 batchSize) external;
    function afterTransferRange(address operator, address from, address to, uint256 firstTokenId, uint256 batchSize) external;
}

interface ICreatorTokenTransferValidator is ITransferSecurityRegistry, ITransferValidator, IEOARegistry {}