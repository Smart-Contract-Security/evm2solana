// SPDX-License-Identifier: MIT
pragma solidity 0.8.20;

interface IERC20 {
    function transferFrom(address from, address to, uint256 amount) external returns (bool);
    function approve(address spender, uint256 amount) external returns (bool);
    function allowance(address owner, address spender) external view returns (uint256);
}

struct SendParam {
    uint32 dstEid;
    bytes32 to;
    uint256 amountLD;
    uint256 minAmountLD;
    bytes extraOptions;
    bytes composeMsg;
    bytes oftCmd;
}

struct MessagingFee {
    uint256 nativeFee;
    uint256 lzTokenFee;
}

struct MessagingReceipt {
    bytes32 guid;
    uint64 nonce;
    MessagingFee fee;
}

interface IOFT {
    function quoteSend(SendParam calldata sendParam, bool payInLzToken) external view returns (MessagingFee memory);
    function send(SendParam calldata sendParam, MessagingFee calldata fee, address refundAddress) external payable returns (MessagingReceipt memory, bytes memory);
}

interface IUtexoSourceEntrypoint {
    struct DepositParams {
        uint256 amountLD;
        uint256 minAmountLD;
        bytes extraOptions;
        bytes payload;
    }

    error InvalidTokenAddress();
    error InvalidOftAddress();
    error InvalidDstEid();
    error InvalidLZAdapter();
    error ZeroAmount();
    error InsufficientNativeFee(uint256 provided, uint256 required);
    error NativeRefundFailed();

    event Deposit(
        bytes32 guid,
        address sender,
        uint256 amountLD,
        uint256 sourceChainId,
        uint256 destinationChainId,
        string destinationAddress,
        uint256 operationId,
        bytes settlementData
    );

    function token() external view returns (address);
    function oft() external view returns (address);
    function dstEid() external view returns (uint32);
    function lzAdapter() external view returns (bytes32);
    function deposit(DepositParams calldata depositParams) external payable returns (bytes32 guid);
    function quote(DepositParams calldata depositParams) external view returns (uint256 nativeFee);
}

@program_id("UtexoSourceEntrypoint111111111111111111111111111")
contract UtexoSourceEntrypoint is IUtexoSourceEntrypoint {
    @payer(payer)
    @space(76)
    constructor(
        address token_,
        address oft_,
        uint32 dstEid_,
        bytes32 lzAdapter_,
        address payer
    ) {
        if (token_ == address(0)) revert InvalidTokenAddress();
        if (oft_ == address(0)) revert InvalidOftAddress();
        if (dstEid_ == 0) revert InvalidDstEid();
        if (lzAdapter_ == bytes32(0)) revert InvalidLZAdapter();

        token = token_;
        oft = oft_;
        dstEid = dstEid_;
        lzAdapter = lzAdapter_;
    }

    @state
    address public override token;

    @state
    address public override oft;

    @state
    uint32 public override dstEid;

    @state
    bytes32 public override lzAdapter;

    function deposit(DepositParams calldata depositParams)
        external
        payable
        override
        returns (bytes32 guid)
    {
        if (depositParams.amountLD == 0) revert ZeroAmount();

        IERC20(token).transferFrom(msg.sender, address(this), depositParams.amountLD);
        uint256 currentAllowance = IERC20(token).allowance(address(this), oft);
        IERC20(token).approve(oft, currentAllowance + depositParams.amountLD);

        (
            uint256 destinationChainId,
            string memory destinationAddress,
            uint256 operationId,
            bytes memory settlementData
        ) = abi.decode(depositParams.payload, (uint256, string, uint256, bytes));

        bytes memory composeMsg = abi.encode(
            block.chainid,
            destinationChainId,
            destinationAddress,
            operationId,
            settlementData
        );

        SendParam memory sp = SendParam({
            dstEid: dstEid,
            to: lzAdapter,
            amountLD: depositParams.amountLD,
            minAmountLD: depositParams.minAmountLD,
            extraOptions: depositParams.extraOptions,
            composeMsg: composeMsg,
            oftCmd: ""
        });

        MessagingFee memory fee = IOFT(oft).quoteSend(sp, false);
        if (msg.value < fee.nativeFee) {
            revert InsufficientNativeFee({ provided: msg.value, required: fee.nativeFee });
        }

        (MessagingReceipt memory receipt, ) =
            IOFT(oft).send{ value: fee.nativeFee }(sp, fee, msg.sender);
        guid = receipt.guid;

        uint256 excess = msg.value - fee.nativeFee;
        if (excess != 0) {
            (bool ok, ) = msg.sender.call{ value: excess }("");
            if (!ok) revert NativeRefundFailed();
        }

        emit Deposit(
            guid,
            msg.sender,
            depositParams.amountLD,
            block.chainid,
            destinationChainId,
            destinationAddress,
            operationId,
            settlementData
        );
    }

    function quote(DepositParams calldata depositParams)
        external
        view
        override
        returns (uint256 nativeFee)
    {
        (
            uint256 destinationChainId,
            string memory destinationAddress,
            uint256 operationId,
            bytes memory settlementData
        ) = abi.decode(depositParams.payload, (uint256, string, uint256, bytes));

        bytes memory composeMsg = abi.encode(
            block.chainid,
            destinationChainId,
            destinationAddress,
            operationId,
            settlementData
        );

        SendParam memory sp = SendParam({
            dstEid: dstEid,
            to: lzAdapter,
            amountLD: depositParams.amountLD,
            minAmountLD: depositParams.minAmountLD,
            extraOptions: depositParams.extraOptions,
            composeMsg: composeMsg,
            oftCmd: ""
        });

        return IOFT(oft).quoteSend(sp, false).nativeFee;
    }
}