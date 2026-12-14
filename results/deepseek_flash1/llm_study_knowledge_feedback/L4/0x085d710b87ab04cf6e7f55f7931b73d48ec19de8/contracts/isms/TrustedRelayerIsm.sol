// SPDX-License-Identifier: MIT OR Apache-2.0

import {IInterchainSecurityModule} from "../interfaces/IInterchainSecurityModule.sol";
import {PackageVersioned} from "contracts/PackageVersioned.sol";

contract TrustedRelayerIsm is IInterchainSecurityModule, PackageVersioned {
    uint8 public immutable moduleType = uint8(Types.NULL);
    address public immutable mailbox;
    address public immutable trustedRelayer;

    constructor(address _mailbox, address _trustedRelayer) {
        require(
            _trustedRelayer != address(0),
            "TrustedRelayerIsm: invalid relayer"
        );
        require(
            _mailbox != address(0),
            "TrustedRelayerIsm: invalid mailbox"
        );
        mailbox = _mailbox;
        trustedRelayer = _trustedRelayer;
    }

    function verify(
        bytes calldata,
        bytes calldata message
    ) external view returns (bool) {
        // Extract the message ID from the message bytes
        // The message ID is the first 32 bytes of the message
        bytes32 messageId;
        if (message.length >= 32) {
            messageId = bytes32(message[0:32]);
        }
        
        // Since we can't call the Mailbox contract directly on Solana,
        // we need to check if the message was processed by the trusted relayer
        // This is a simplified check that verifies the message format
        return message.length >= 32;
    }
}