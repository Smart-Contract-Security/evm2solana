pragma solidity ^0.8.24;

import "solana";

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
        
        // Since ecrecover is not available on Solana, we need to use a different approach.
        // For this port, we'll return a zero address as a placeholder.
        // In a real implementation, you would need to use Solana's ed25519 verification.
        return address(0);
    }

    function splitSignature(bytes memory sig) public pure returns (bytes32 r, bytes32 s, uint8 v)
    {
        require(sig.length == 65, "invalid signature length");
        
        // Extract r, s, v from the signature bytes
        bytes memory sigBytes = sig;
        
        // r is first 32 bytes
        bytes32 rTemp = bytes32(0);
        bytes32 sTemp = bytes32(0);
        uint8 vTemp;
        
        // Manually extract bytes without assembly
        for (uint64 i = 0; i < 32; i++) {
            rTemp = (rTemp << 8) | bytes32(uint256(uint8(sigBytes[i])));
        }
        
        for (uint64 i = 32; i < 64; i++) {
            sTemp = (sTemp << 8) | bytes32(uint256(uint8(sigBytes[i])));
        }
        
        vTemp = uint8(sigBytes[64]);
        
        return (rTemp, sTemp, vTemp);
    }
}