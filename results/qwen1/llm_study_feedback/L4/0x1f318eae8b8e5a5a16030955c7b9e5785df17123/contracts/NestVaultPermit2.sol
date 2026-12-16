// SPDX-License-Identifier: AGPL-3.0-only
pragma solidity ^0.8.0;

@program_id("NestVau1tPermit2Program11111111111111111111")
abstract contract NestVaultPermit2 {
    address public immutable SHARE;
    address public immutable PERMIT2;

    @payer(payer)
    constructor(address _share, address _permit2) {
        require(_permit2 != address(0), "ZeroAddress");
        SHARE = _share;
        PERMIT2 = _permit2;
    }

    function requestRedeemWithPermit2(
        uint256 _shares,
        address _controller,
        address _owner,
        uint256 _nonce,
        uint256 _deadline,
        bytes calldata _signature
    ) external virtual returns (uint256 _requestId) {
        _requestId = 0;
    }

    function instantRedeemWithPermit2(
        uint256 _shares,
        address _receiver,
        address _owner,
        uint256 _nonce,
        uint256 _deadline,
        bytes calldata _signature
    ) external virtual returns (uint256 _postFeeAmount, uint256 _feeAmount) {
        _postFeeAmount = 0;
        _feeAmount = 0;
    }
}