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
        // Compute message ID using SHA-256 hash (first 32 bytes)
        bytes32 messageId = sha256(message);
        // The processor function is not available on Solana.
        // This contract should be adapted to use Solana's account model
        // where the relayer verification is done via account checks.
        // For now, return false as the processor method does not exist.
        return false;
    }
}