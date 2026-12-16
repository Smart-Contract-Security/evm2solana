// SPDX-License-Identifier: MIT

interface IMessagingContext {
    @account(dataAccount)
    function isSendingMessage() external view returns (bool);

    @account(dataAccount)
    function getSendContext() external view returns (uint32 dstEid, address sender);
}