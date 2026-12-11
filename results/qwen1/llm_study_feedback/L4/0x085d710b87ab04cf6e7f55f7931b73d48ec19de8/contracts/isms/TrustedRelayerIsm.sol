// SPDX-License-Identifier: MIT OR Apache-2.0
pragma solidity >=0.8.0;

interface IInterchainSecurityModule {
    enum Types {
        UNUSED,
        ROUTING,
        AGGREGATION,
        LEGACY_MULTISIG,
        MERKLE_ROOT_MULTISIG,
        MESSAGE_ID_MULTISIG,
        NULL,
        CCIP_READ,
        ARB_L2_TO_L1,
        OP_L2_TO_L1
    }
    function moduleType() external view returns (uint8);
    function verify(bytes calldata metadata, bytes calldata message) external view returns (bool);
}

library Message {
    function id(bytes memory message) internal pure returns (bytes32) {
        return keccak256(message);
    }
}

contract PackageVersioned {
    function PACKAGE_VERSION() public pure virtual returns (string memory) {
        return "1.0.0";
    }
}

@program_id("Truste1ayerIsm11111111111111111111111111")
contract TrustedRelayerIsm is IInterchainSecurityModule, PackageVersioned {
    using Message for bytes;

    uint8 public moduleType = uint8(IInterchainSecurityModule.Types.NULL);
    address public mailboxAddress;
    mapping(bytes32 => address) public processors;
    address public trustedRelayer;

    constructor(address _mailbox, address _trustedRelayer) {
        require(
            _trustedRelayer != address(0),
            "TrustedRelayerIsm: invalid relayer"
        );
        mailboxAddress = _mailbox;
        trustedRelayer = _trustedRelayer;
    }

    function processor(bytes32 messageId) public view returns (address) {
        return processors[messageId];
    }

    function verify(
        bytes calldata,
        bytes calldata message
    ) external view returns (bool) {
        bytes memory msgBytes = message;
        return processor(msgBytes.id()) == trustedRelayer;
    }
}