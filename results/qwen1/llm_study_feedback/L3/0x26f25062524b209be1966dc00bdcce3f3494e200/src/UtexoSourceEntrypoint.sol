// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

interface IERC20 {
    function transferFrom(address from, address to, uint256 amount) external returns (bool);
    function approve(address spender, uint256 amount) external returns (bool);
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

    event Deposit(
        bytes32 indexed guid,
        address indexed sender,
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

@program_id("UtexoSourceEntrypoint11111111111111111111111")
contract UtexoSourceEntrypoint is IUtexoSourceEntrypoint {
    address public override token;
    address public override oft;
    uint32  public override dstEid;
    bytes32 public override lzAdapter;

    bool private _locked;

    modifier nonReentrant() {
        require(!_locked, "ReentrancyGuard: reentrant call");
        _locked = true;
        _;
        _locked = false;
    }

    @payer(payer)
    constructor(
        address payer,
        address token_,
        address oft_,
        uint32  dstEid_,
        bytes32 lzAdapter_
    ) {
        require(token_ != address(0), "InvalidTokenAddress");
        require(oft_ != address(0), "InvalidOftAddress");
        require(dstEid_ != 0, "InvalidDstEid");
        require(lzAdapter_ != bytes32(0), "InvalidLZAdapter");

        token     = token_;
        oft       = oft_;
        dstEid    = dstEid_;
        lzAdapter = lzAdapter_;
    }

    function deposit(DepositParams calldata depositParams)
        external
        payable
        override
        nonReentrant
        returns (bytes32 guid)
    {
        require(depositParams.amountLD != 0, "ZeroAmount");

        require(IERC20(token).transferFrom(msg.sender, address(this), depositParams.amountLD), "transferFrom failed");
        require(IERC20(token).approve(oft, depositParams.amountLD), "approve failed");

        (
            uint256 destinationChainId,
            string memory destinationAddress,
            uint256 operationId,
            bytes memory settlementData
        ) = abi.decode(depositParams.payload, (uint256, string, uint256, bytes));

        uint256 chainId = uint256(block.timestamp);

        bytes memory composeMsg = abi.encode(
            chainId,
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

        MessagingFee memory fee = IOFT(oft).quoteSend(sp, false);
        require(msg.value >= fee.nativeFee, "InsufficientNativeFee");

        (MessagingReceipt memory receipt, ) =
            IOFT(oft).send{ value: fee.nativeFee }(sp, fee, msg.sender);
        guid = receipt.guid;

        uint256 excess = msg.value - fee.nativeFee;
        if (excess != 0) {
            (bool ok, ) = msg.sender.call{ value: excess }("");
            require(ok, "NativeRefundFailed");
        }

        emit Deposit(
            guid,
            msg.sender,
            depositParams.amountLD,
            chainId,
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

        uint256 chainId = uint256(block.timestamp);

        bytes memory composeMsg = abi.encode(
            chainId,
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
        return IOFT(oft).quoteSend(sp, false).nativeFee;
    }
}