// SPDX-License-Identifier: MIT
pragma solidity 0.8.20;

import { IERC20 }    from '@openzeppelin/contracts/token/ERC20/IERC20.sol';
import { SafeERC20 } from '@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol';

import { IOFT, SendParam }                from '@layerzerolabs/lz-evm-oapp-v2/contracts/oft/interfaces/IOFT.sol';
import { MessagingFee, MessagingReceipt } from '@layerzerolabs/lz-evm-protocol-v2/contracts/interfaces/ILayerZeroEndpointV2.sol';

/// @title UtexoSourceEntrypoint
/// @notice Utexo's user-facing deposit contract on source chains (Ethereum, OP, Base, …).
/// @dev
///     ┌────────────┐ transferFrom  ┌────────────────────┐   OFT.send    ┌──────────────┐
///     │  user EOA  │──────────────▶│ UtexoSource        │──────────────▶│ USDT0 OFT    │
///     └────────────┘               │ Entrypoint (this)  │               └──────┬───────┘
///                                  └────────────────────┘                      │
///                                                                              │ LayerZero
///                                                                              ▼
///                                                               ┌──────────────────────┐
///                                                               │ UtexoLZAdapter       │
///                                                               │ (destination chain)  │
///                                                               └──────────────────────┘
///
///     Properties:
///       • Stateless — only immutables.
///       • Non-upgradeable. Replacement = redeploy; no owner, no pause, no admin.
///       • `dstEid` and `lzAdapter` are fixed at construction and cannot be
///         re-pointed at a different destination by the caller or anyone else.
///       • `composeMsg` is built by the entrypoint as
///         `abi.encode(chainId, destinationChainId, destinationAddress, operationId, settlementData)`,
///         where the destination fields and `settlementData` are extracted from
///         the caller-supplied `payload` blob via `abi.decode`. All chain
///         identifiers are `uint256` (real `chainId` for EVM endpoints,
///         backend-assigned ids above the EVM range). `settlementData` is an opaque blob whose layout
///         is dictated by the destination route's `SettlementModule` on
///         Arbitrum — the entrypoint plumbs it through unchanged. For routes
///         registered with `NullSettlementModule` (the default for LZ-adapter
///         flows) it is empty (`""`). A malformed `payload` reverts here on the
///         source chain so no LZ fee is ever paid for an un-decodable compose,
///         and the `sourceChainId` part is non-spoofable.
///       • LayerZero fee is re-quoted on-chain; surplus `msg.value` is refunded to
///         `msg.sender`.
contract UtexoSourceEntrypoint {
    using SafeERC20 for IERC20;

    // =========================================================================
    // Immutables
    // =========================================================================

    address public immutable token;
    address public immutable oft;
    uint32  public immutable dstEid;
    bytes32 public immutable lzAdapter;

    // =========================================================================
    // Constructor
    // =========================================================================

    /// @param token_      ERC-20 that will be pulled from users and forwarded into
    ///                    the OFT. On Ethereum this is canonical USDT; on chains
    ///                    where USDT0 is native this is the USDT0 token itself.
    /// @param oft_        USDT0 OFT on this chain.
    /// @param dstEid_     LayerZero endpoint id of the destination chain (Arbitrum).
    /// @param lzAdapter_  `UtexoLZAdapter` address on the destination chain, encoded
    ///                    as bytes32 (address left-padded, per LayerZero V2 convention).
    constructor(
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

    // =========================================================================
    // User entry point
    // =========================================================================

    struct DepositParams {
        uint256 amountLD;
        uint256 minAmountLD;
        bytes extraOptions;
        bytes payload;
    }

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

    function deposit(DepositParams calldata depositParams)
        external
        payable
        returns (bytes32 guid)
    {
        require(depositParams.amountLD != 0, "ZeroAmount");

        // 1. Pull the user's tokens into this contract, then allow the OFT to pull
        //    exactly `amountLD` on `send()`. The OFT consumes the entire allowance
        //    via `transferFrom`;
        IERC20(token).safeTransferFrom(msg.sender, address(this), depositParams.amountLD);
        IERC20(token).safeIncreaseAllowance(oft, depositParams.amountLD);

        // 2. Decode the caller's payload to validate format and extract the
        //    destination fields, then re-encode the actual `composeMsg` with
        //    `chainId` prepended. A malformed `payload` reverts here —
        //    on the source chain, before any LZ fee is paid — so honest deposits
        //    can never feed malformed bytes into `UtexoLZAdapter.lzCompose`.
        (
            uint256 destinationChainId,
            string memory destinationAddress,
            uint256 operationId,
            bytes memory settlementData
        ) = abi.decode(depositParams.payload, (uint256, string, uint256, bytes));

        bytes memory composeMsg = abi.encode(
            chainId(),
            destinationChainId,
            destinationAddress,
            operationId,
            settlementData
        );

        // 3. Build the LayerZero send parameters. `dstEid` and `to` are immutable
        //    on this contract — the caller cannot redirect the funds.
        SendParam memory sp = SendParam({
            dstEid:       dstEid,
            to:           lzAdapter,
            amountLD:     depositParams.amountLD,
            minAmountLD:  depositParams.minAmountLD,
            extraOptions: depositParams.extraOptions,
            composeMsg:   composeMsg,
            oftCmd:       ''
        });

        // 4. Re-quote the LayerZero fee on-chain. This defends against the window
        //    between `quoteSend` off-chain and transaction inclusion, during which
        //    LayerZero pricing may change.
        MessagingFee memory fee = IOFT(oft).quoteSend(sp, false);
        require(msg.value >= fee.nativeFee, "InsufficientNativeFee");

        // 5. Forward exactly `fee.nativeFee` to the OFT; refund surplus ourselves.
        //    Using `msg.sender` as `refundAddress` is defensive only: with this call
        //    shape the OFT has no surplus to refund.
        (MessagingReceipt memory receipt, ) =
            IOFT(oft).send{ value: fee.nativeFee }(sp, fee, msg.sender);
        guid = receipt.guid;

        // 6. Refund the user's native surplus (msg.value - nativeFee).
        uint256 excess = msg.value - fee.nativeFee;
        if (excess != 0) {
            (bool ok, ) = msg.sender.call{ value: excess }('');
            require(ok, "NativeRefundFailed");
        }

        emit Deposit(
            guid,
            msg.sender,
            depositParams.amountLD,
            chainId(),
            destinationChainId,
            destinationAddress,
            operationId,
            settlementData
        );
    }

    function quote(DepositParams calldata depositParams)
        external
        view
        returns (uint256 nativeFee)
    {
        // Mirror `deposit`'s payload handling so the quote covers the exact
        // composeMsg the actual send would carry.
        (
            uint256 destinationChainId,
            string memory destinationAddress,
            uint256 operationId,
            bytes memory settlementData
        ) = abi.decode(depositParams.payload, (uint256, string, uint256, bytes));

        bytes memory composeMsg = abi.encode(
            chainId(),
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
            oftCmd:       ''
        });
        return IOFT(oft).quoteSend(sp, false).nativeFee;
    }

    function chainId() internal view returns (uint256) {
        return 1;
    }
}