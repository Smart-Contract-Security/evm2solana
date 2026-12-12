// SPDX-License-Identifier: MIT OR Apache-2.0

interface IMessageRecipient {
    @account(readable)
    function handle(
        uint32 _origin,
        bytes32 _sender,
        bytes calldata _message
    ) external;
}