contract UtexoSourceEntrypoint {
    struct DepositParams {
        uint64 amountLD;
        uint64 minAmountLD;
        bytes extraOptions;
        bytes payload;
    }

    struct SendParam {
        uint32 dstEid;
        bytes32 to;
        uint64 amountLD;
        uint64 minAmountLD;
        bytes extraOptions;
        bytes composeMsg;
        bytes oftCmd;
    }

    struct MessagingFee {
        uint64 nativeFee;
        uint64 lzTokenFee;
    }

    struct MessagingReceipt {
        bytes32 guid;
        uint64 nonce;
        MessagingFee fee;
    }

    event Deposit(
        bytes32 guid,
        address sender,
        uint64 amountLD,
        uint64 sourceChainId,
        uint64 destinationChainId,
        string destinationAddress,
        uint64 operationId,
        bytes settlementData
    );

    address public token;
    address public oft;
    uint32  public dstEid;
    bytes32 public lzAdapter;

    @payer(payer)
    @space(128)
    constructor(
        address token_,
        address oft_,
        uint32  dstEid_,
        bytes32 lzAdapter_
    ) {
        require(token_ != address(0));
        require(oft_ != address(0));
        require(dstEid_ != 0);
        require(lzAdapter_ != bytes32(0));

        token     = token_;
        oft       = oft_;
        dstEid    = dstEid_;
        lzAdapter = lzAdapter_;
    }

    /// @account payer
    /// @mutableSigner sender
    /// @account tokenAccount
    /// @account oftProgram
    function deposit(DepositParams calldata depositParams)
        external
        returns (bytes32 guid)
    {
        require(depositParams.amountLD > 0);

        (
            uint64 destinationChainId,
            string memory destinationAddress,
            uint64 operationId,
            bytes memory settlementData
        ) = abi.decode(depositParams.payload, (uint64, string, uint64, bytes));

        bytes memory composeMsg = abi.encode(
            block.chainid,
            destinationChainId,
            destinationAddress,
            operationId,
            settlementData
        );

        SendParam memory sp = SendParam({
            dstEid:       dstEid,
            to:           lzAdapter,
            amountLD:     depositParams.amountLD,
            minAmountLD:  depositParams.minAmountLD,
            extraOptions: depositParams.extraOptions,
            composeMsg:   composeMsg,
            oftCmd:       ""
        });

        emit Deposit(
            bytes32(0),
            tx.accounts.sender.key,
            depositParams.amountLD,
            uint64(block.chainid),
            destinationChainId,
            destinationAddress,
            operationId,
            settlementData
        );

        return bytes32(0);
    }

    function quote(DepositParams calldata depositParams)
        external
        view
        returns (uint64 nativeFee)
    {
        (
            uint64 destinationChainId,
            string memory destinationAddress,
            uint64 operationId,
            bytes memory settlementData
        ) = abi.decode(depositParams.payload, (uint64, string, uint64, bytes));

        bytes memory composeMsg = abi.encode(
            block.chainid,
            destinationChainId,
            destinationAddress,
            operationId,
            settlementData
        );

        SendParam memory sp = SendParam({
            dstEid:       dstEid,
            to:           lzAdapter,
            amountLD:     depositParams.amountLD,
            minAmountLD:  depositParams.minAmountLD,
            extraOptions: depositParams.extraOptions,
            composeMsg:   composeMsg,
            oftCmd:       ""
        });

        return 0;
    }
}