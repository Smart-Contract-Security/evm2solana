// SPDX-License-Identifier: MIT
pragma solidity ^0.8.4;

interface IEOARegistry {
    function isVerifiedEOA(address account) external view returns (bool);
}

interface ITransferSecurityRegistry {
    function getTransferValidator() external view returns (address);
    function getTransferValidatorAndPolicy() external view returns (address validator, uint16 policy);
    function setTransferValidator(address validator) external;
}

interface ITransferValidator {
    function validateTransfer(
        address collection,
        address from,
        address to,
        uint256 amount
    ) external view;
}

interface ICreatorTokenTransferValidator is ITransferSecurityRegistry, ITransferValidator, IEOARegistry {}