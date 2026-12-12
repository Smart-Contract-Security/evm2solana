interface IInterchainSecurityModule {
    function moduleType() external view returns (uint8);
    function verify(bytes calldata metadata, bytes calldata message) external view returns (bool);
}

interface IPostDispatchHook {
    function hookType() external view returns (uint8);
    function postDispatch(bytes calldata metadata, bytes calldata message) external;
    function quoteDispatch(bytes calldata metadata, bytes calldata message) external view returns (uint64 fee);
}

interface IMailbox {
    event Dispatch(
        address sender,
        uint32 destination,
        bytes32 recipient,
        bytes message
    );

    event DispatchId(bytes32 messageId);

    event ProcessId(bytes32 messageId);

    event Process(
        uint32 origin,
        bytes32 sender,
        address recipient
    );

    function localDomain() external view returns (uint32);

    function delivered(bytes32 messageId) external view returns (bool);

    function defaultIsm() external view returns (address);

    function defaultHook() external view returns (address);

    function requiredHook() external view returns (address);

    function latestDispatchedId() external view returns (bytes32);

    function nonce() external view returns (uint32);

    function dispatch(
        uint32 destinationDomain,
        bytes32 recipientAddress,
        bytes calldata messageBody
    ) external returns (bytes32 messageId);

    function quoteDispatch(
        uint32 destinationDomain,
        bytes32 recipientAddress,
        bytes calldata messageBody
    ) external view returns (uint64 fee);

    function dispatch(
        uint32 destinationDomain,
        bytes32 recipientAddress,
        bytes calldata body,
        bytes calldata defaultHookMetadata
    ) external returns (bytes32 messageId);

    function quoteDispatch(
        uint32 destinationDomain,
        bytes32 recipientAddress,
        bytes calldata messageBody,
        bytes calldata defaultHookMetadata
    ) external view returns (uint64 fee);

    function dispatch(
        uint32 destinationDomain,
        bytes32 recipientAddress,
        bytes calldata body,
        bytes calldata customHookMetadata,
        address customHook
    ) external returns (bytes32 messageId);

    function quoteDispatch(
        uint32 destinationDomain,
        bytes32 recipientAddress,
        bytes calldata messageBody,
        bytes calldata customHookMetadata,
        address customHook
    ) external view returns (uint64 fee);

    function process(
        bytes calldata metadata,
        bytes calldata message
    ) external;

    function recipientIsm(
        address recipient
    ) external view returns (address module);
}