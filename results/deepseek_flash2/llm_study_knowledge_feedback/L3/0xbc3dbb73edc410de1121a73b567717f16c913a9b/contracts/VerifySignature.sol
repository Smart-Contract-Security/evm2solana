pragma solidity ^0.8.24;

import "solana";

contract VerifySignature {
    function getMessageHash(
        address _to,
        uint64 _amount,
        string memory _message,
        uint64 _id
    ) public pure returns (bytes32) {
        return sha256(abi.encodePacked(_to, _amount, _message, _id));
    }
    
    function getEthSignedMessageHash(bytes32 _messageHash) public pure returns (bytes32)
    {
        return sha256(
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
        // ecrecover is not available on Solana, return a zero address
        return address(0);
    }

    function splitSignature(bytes memory sig) public pure returns (bytes32 r, bytes32 s, uint8 v)
    {
        require(sig.length == 65, "invalid signature length");
        
        // Extract r, s, v from the signature bytes
        bytes memory sigBytes = sig;
        
        // r is bytes 0-31
        r = bytesToBytes32(sigBytes, 0);
        // s is bytes 32-63
        s = bytesToBytes32(sigBytes, 32);
        // v is byte 64
        v = uint8(sigBytes[64]);
    }

    function bytesToBytes32(bytes memory data, uint256 offset) internal pure returns (bytes32 result) {
        require(data.length >= offset + 32, "invalid data length");
        bytes32 resultBytes;
        for (uint256 i = 0; i < 32; i++) {
            resultBytes = resultBytes | (bytes32(uint256(uint8(data[offset + i])) << (248 - i * 8)));
        }
        return resultBytes;
    }
}