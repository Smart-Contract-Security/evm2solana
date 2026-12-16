// SPDX-License-Identifier: MIT

pragma solidity ^0.8.20;

struct MessagingParams {
    uint32 dstEid;
    bytes32 receiver;
    bytes message;
    bytes options;
    bool payInLzToken;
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

interface IERC20 {
    function transferFrom(address from, address to, uint256 amount) external returns (bool);
}

library SafeERC20 {
    function safeTransferFrom(IERC20 token, address from, address to, uint256 amount) internal {
        require(token.transferFrom(from, to, amount));
    }
}

interface IEndpoint {
    function quote(MessagingParams calldata params, address sender) external view returns (MessagingFee memory);
    function send(MessagingParams calldata params, address refundAddress) external returns (MessagingReceipt memory);
    function lzToken() external view returns (address);
}

@program_id("AppCore111111111111111111111111111111111111")
contract OAppCore {
    address public endpoint;

    constructor(address _endpoint) {
        endpoint = _endpoint;
    }

    function _getPeerOrRevert(uint32 _dstEid) internal view virtual returns (bytes32) {
        return bytes32(0);
    }
}

@program_id("AppSender11111111111111111111111111111111111")
abstract contract OAppSender is OAppCore {
    using SafeERC20 for IERC20;

    uint64 internal constant SENDER_VERSION = 1;

    function oAppVersion() public view virtual returns (uint64 senderVersion, uint64 receiverVersion) {
        return (SENDER_VERSION, 0);
    }

    function _quote(
        uint32 _dstEid,
        bytes memory _message,
        bytes memory _options,
        bool _payInLzToken
    ) internal view virtual returns (MessagingFee memory fee) {
        MessagingParams memory params = MessagingParams(_dstEid, _getPeerOrRevert(_dstEid), _message, _options, _payInLzToken);
        fee = IEndpoint(endpoint).quote{accounts: [address(this)]}(params, address(this));
    }

    function _lzSend(
        uint32 _dstEid,
        bytes memory _message,
        bytes memory _options,
        MessagingFee memory _fee,
        address _refundAddress
    ) internal virtual returns (MessagingReceipt memory receipt) {
        uint256 messageValue = _payNative(_fee.nativeFee);
        if (_fee.lzTokenFee > 0) _payLzToken(_fee.lzTokenFee);

        MessagingParams memory params = MessagingParams(_dstEid, _getPeerOrRevert(_dstEid), _message, _options, _fee.lzTokenFee > 0);
        receipt = IEndpoint(endpoint).send{accounts: [_refundAddress]}(params, _refundAddress);
    }

    function _payNative(uint256 _nativeFee) internal virtual returns (uint256 nativeFee) {
        require(_nativeFee == 0);
        return _nativeFee;
    }

    function _payLzToken(uint256 _lzTokenFee) internal virtual {
        address lzTokenAddr = IEndpoint(endpoint).lzToken{accounts: []}();
        require(lzTokenAddr != address(0));

        IERC20(lzTokenAddr).safeTransferFrom(msg.sender, endpoint, _lzTokenFee);
    }
}