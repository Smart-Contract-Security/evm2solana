// SPDX-License-Identifier: GPL-3.0
pragma solidity ^0.8.0;

library ConstantLib {
    uint256 internal constant PUBLIC_KEY_LENGTH = 48;
    uint256 internal constant SIGNATURE_LENGTH = 96;

    uint256 internal constant ACTIVATION_DEPOSIT_AMOUNT = 32_000_000_000_000_000_000;
    uint256 internal constant MIN_TOP_UP_AMOUNT = 1_000_000_000_000_000_000;
    uint256 internal constant MAX_DEPOSIT_AMOUNT = 2_048_000_000_000_000_000_000;
    uint256 internal constant MAX_DEPOSIT_DATA_AHEAD = 100;

    uint256 internal constant WC_0X02_PREFIX = 0x02 << 248;

    uint16 internal constant TOTAL_BASIS_POINTS = 10000;
    uint16 internal constant MIN_SERVICE_RATE = 100;
    uint16 internal constant MIN_CONTRIBUTION_RATE = 500;

    address internal constant ETH_SENTINEL = address(0xEeeeeEeeeEeEeeEeEeEeeEEEeeeeEeeeeeeeEEeE);
    uint256 internal constant OWNER_TRANSFER_GAS_LIMIT = 100_000;

    address internal constant WITHDRAWAL_REQUEST = address(0x00000961Ef480Eb55e80D19ad83579A64c007002);
    uint256 internal constant WITHDRAWAL_AMOUNT_LENGTH = 8;
    uint256 internal constant WITHDRAWAL_REQUEST_CALLDATA_LENGTH = 56;

    bytes32 internal constant ZERO_SIGNATURE_ROOT =
        0xdb56114e00fdd4c1f85c892bf35ac9a89289aaecb1ebd0a96cde606a748b5d71;
}