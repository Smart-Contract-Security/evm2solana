import "solana";

struct CollectionSecurityPolicy {
    bool enforce;
}

@program_id("11111111111111111111111111111111")
interface ICreatorTokenTransferValidator {
}

@program_id("11111111111111111111111111111111")
interface ICreatorToken {
    event TransferValidatorUpdated(address oldValidator, address newValidator);

    @account(transferValidator)
    function getTransferValidator() external view returns (address);
    function getSecurityPolicy() external view returns (CollectionSecurityPolicy memory);
    function getWhitelistedOperators() external view returns (address[] memory);
    function getPermittedContractReceivers() external view returns (address[] memory);
    function isOperatorWhitelisted(address operator) external view returns (bool);
    function isContractReceiverPermitted(address receiver) external view returns (bool);
    function isTransferAllowed(address caller, address from, address to) external view returns (bool);
}