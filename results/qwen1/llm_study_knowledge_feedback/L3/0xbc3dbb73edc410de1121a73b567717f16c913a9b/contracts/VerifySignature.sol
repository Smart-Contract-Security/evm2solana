contract VerifySignature {
    function getMessageHash(
        address _to,
        uint64 _amount,
        string memory _message,
        uint64 _id
    ) public pure returns (bytes32) {
        return keccak256(abi.encodePacked(_to, _amount, _message, _id));
    }

    function getEthSignedMessageHash(bytes32 _messageHash) public pure returns (bytes32)
    {
        return keccak256(
            abi.encodePacked("\x19Ethereum Signed Message:\n32", _messageHash)
        );
    }

    function verify(
        uint64 _id,
        address _to,
        uint64 _amount,
        string memory _message,
        bytes memory signature
    ) public pure returns (address) {
        bytes32 messageHash = getMessageHash(_to, _amount, _message, _id);
        bytes32 ethSignedMessageHash = getEthSignedMessageHash(messageHash);
        return recoverSigner(ethSignedMessageHash, signature);
    }

    function recoverSigner(
        bytes32 _ethSignedMessageHash,
        bytes memory _signature
    ) public pure returns (address) {
        (bytes32 r, bytes32 s, uint8 v) = splitSignature(_signature);
        // ecrecover is not available on Solana; returning zero address as placeholder
        return address(0);
    }

    function splitSignature(bytes memory sig) public pure returns (bytes32 r, bytes32 s, uint8 v)
    {
        require(sig.length == 65);
        for (uint64 i = 0; i < 32; i++) {
            r |= bytes32(uint256(uint8(sig[i]))) << (8 * (31 - i));
        }
        for (uint64 i = 0; i < 32; i++) {
            s |= bytes32(uint256(uint8(sig[32 + i]))) << (8 * (31 - i));
        }
        v = uint8(sig[64]);
    }
}