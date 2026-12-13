// SPDX-License-Identifier: MIT
pragma solidity ^0.8.4;

interface IEOARegistry {
    function isVerifiedEOA(address account) external view returns (bool);
}

interface ITransferSecurityRegistry {
    function setTransferSecurityLevel(uint256 level) external;
    function getTransferSecurityLevel() external view returns (uint256);
    function setTransferValidator(address validator) external;
    function getTransferValidator() external view returns (address);
    function setOperatorWhitelist(address[] calldata operators) external;
    function getOperatorWhitelist() external view returns (address[] memory);
    function setAllowedEOAs(address[] calldata eoas) external;
    function getAllowedEOAs() external view returns (address[] memory);
    function isOperatorWhitelisted(address operator) external view returns (bool);
    function isAllowedEOA(address eoa) external view returns (bool);
}

interface ITransferValidator {
    function validateTransfer(address caller, address from, address to, uint256 tokenId) external view;
    function validateTransfer(address caller, address from, address to, uint256 tokenId, uint256 value) external view;
    function validateTransfer(address caller, address from, address to, uint256[] calldata tokenIds) external view;
    function validateTransfer(address caller, address from, address to, uint256[] calldata tokenIds, uint256[] calldata values) external view;
}

interface ICreatorTokenTransferValidator is ITransferSecurityRegistry, ITransferValidator, IEOARegistry {}