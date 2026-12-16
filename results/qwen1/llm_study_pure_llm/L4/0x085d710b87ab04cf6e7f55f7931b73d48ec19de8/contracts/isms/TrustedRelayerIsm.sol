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
        WEIGHT_MERKLE_ROOT_MULTISIG,
        WEIGHT_MESSAGE_ID_MULTISIG
    }
    function moduleType() external view returns (uint8);
    function verify(bytes calldata metadata, bytes calldata message) external view returns (bool);
}

library Message {
    function id(bytes memory _message) internal pure returns (bytes32) {
        return keccak256(_message);
    }
}

contract Mailbox {
    mapping(bytes32 => address) public processors;
    function processor(bytes32 _id) public view returns (address) {
        return processors[_id];
    }
}

contract PackageVersioned {
    function PACKAGE_VERSION() public pure virtual returns (string memory) {
        return "1.0.0";
    }
}

contract TrustedRelayerIsm is IInterchainSecurityModule, PackageVersioned {
    using Message for bytes;

    uint8 public moduleType = uint8(Types.NULL);
    Mailbox public mailbox;
    address public trustedRelayer;

    constructor(address _mailbox, address _trustedRelayer) {
        require(
            _trustedRelayer != address(0),
            "TrustedRelayerIsm: invalid relayer"
        );
        mailbox = Mailbox(_mailbox);
        trustedRelayer = _trustedRelayer;
    }

    function verify(
        bytes calldata,
        bytes calldata message
    ) external view returns (bool) {
        return mailbox.processor(message.id()) == trustedRelayer;
    }
}