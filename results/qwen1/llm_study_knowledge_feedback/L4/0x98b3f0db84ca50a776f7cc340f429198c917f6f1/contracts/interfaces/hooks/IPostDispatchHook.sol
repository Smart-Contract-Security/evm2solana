// SPDX-License-Identifier: MIT OR Apache-2.0

interface IPostDispatchHook {
    enum HookTypes {
        UNUSED,
        ROUTING,
        AGGREGATION,
        MERKLE_TREE,
        INTERCHAIN_GAS_PAYMASTER,
        FALLBACK_ROUTING,
        ID_AUTH_ISM,
        PAUSABLE,
        PROTOCOL_FEE,
        DEPRECATED,
        RATE_LIMITED,
        ARB_L2_TO_L1,
        OP_L2_TO_L1,
        MAILBOX_DEFAULT_HOOK,
        AMOUNT_ROUTING,
        CCTP,
        TIMELOCK_ROUTING,
        PREDICATE_ROUTER_WRAPPER
    }

    function hookType() external view returns (uint8);

    function supportsMetadata(
        bytes calldata metadata
    ) external view returns (bool);

    function postDispatch(
        bytes calldata metadata,
        bytes calldata message
    ) external;

    function quoteDispatch(
        bytes calldata metadata,
        bytes calldata message
    ) external view returns (uint64);
}