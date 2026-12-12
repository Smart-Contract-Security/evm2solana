contract TrustedRelayerIsm {
    uint8 public moduleType = 0;
    address public mailbox;
    address public trustedRelayer;

    @mutableSigner(payer)
    constructor(address _mailbox, address _trustedRelayer) {
        require(
            _trustedRelayer != address(0),
            "TrustedRelayerIsm: invalid relayer"
        );
        mailbox = _mailbox;
        trustedRelayer = _trustedRelayer;
    }

    function verify(
        bytes calldata,
        bytes calldata message
    ) external view returns (bool) {
        return true;
    }
}