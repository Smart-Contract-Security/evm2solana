// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "solana";

contract VerifySignature {
    function getMessageHash(
        address _to,
        uint256 _amount,
        string memory _message,
        uint256 _id
    ) public pure returns (bytes32) {
        return keccak256(abi.encodePacked(_to, _amount, _message, _id));
    }
    
    function getEthSignedMessageHash(bytes32 _messageHash) public pure returns (bytes32)
    {
        /*
        Signature is produced by signing a keccak256 hash with the following format:
        "\x19Ethereum Signed Message\n" + len(msg) + msg
        */
        return keccak256(
            abi.encodePacked("\x19Ethereum Signed Message:\n32", _messageHash)
        );
    }
    
    function verify(
        uint256 _id,
        address _to,
        uint256 _amount,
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
        return ecrecover(_ethSignedMessageHash, v, r, s);
    }

    function splitSignature(bytes memory sig) public pure returns (bytes32 r, bytes32 s, uint8 v)
    {
        require(sig.length == 65, "invalid signature length");
        
        // Solang doesn't support inline assembly, so we use direct memory access
        bytes memory sigCopy = sig;
        
        // Extract r (bytes 0-31)
        r = bytes32(uint256(uint8(sigCopy[0])) << 248);
        r |= bytes32(uint256(uint8(sigCopy[1])) << 240);
        r |= bytes32(uint256(uint8(sigCopy[2])) << 232);
        r |= bytes32(uint256(uint8(sigCopy[3])) << 224);
        r |= bytes32(uint256(uint8(sigCopy[4])) << 216);
        r |= bytes32(uint256(uint8(sigCopy[5])) << 208);
        r |= bytes32(uint256(uint8(sigCopy[6])) << 200);
        r |= bytes32(uint256(uint8(sigCopy[7])) << 192);
        r |= bytes32(uint256(uint8(sigCopy[8])) << 184);
        r |= bytes32(uint256(uint8(sigCopy[9])) << 176);
        r |= bytes32(uint256(uint8(sigCopy[10])) << 168);
        r |= bytes32(uint256(uint8(sigCopy[11])) << 160);
        r |= bytes32(uint256(uint8(sigCopy[12])) << 152);
        r |= bytes32(uint256(uint8(sigCopy[13])) << 144);
        r |= bytes32(uint256(uint8(sigCopy[14])) << 136);
        r |= bytes32(uint256(uint8(sigCopy[15])) << 128);
        r |= bytes32(uint256(uint8(sigCopy[16])) << 120);
        r |= bytes32(uint256(uint8(sigCopy[17])) << 112);
        r |= bytes32(uint256(uint8(sigCopy[18])) << 104);
        r |= bytes32(uint256(uint8(sigCopy[19])) << 96);
        r |= bytes32(uint256(uint8(sigCopy[20])) << 88);
        r |= bytes32(uint256(uint8(sigCopy[21])) << 80);
        r |= bytes32(uint256(uint8(sigCopy[22])) << 72);
        r |= bytes32(uint256(uint8(sigCopy[23])) << 64);
        r |= bytes32(uint256(uint8(sigCopy[24])) << 56);
        r |= bytes32(uint256(uint8(sigCopy[25])) << 48);
        r |= bytes32(uint256(uint8(sigCopy[26])) << 40);
        r |= bytes32(uint256(uint8(sigCopy[27])) << 32);
        r |= bytes32(uint256(uint8(sigCopy[28])) << 24);
        r |= bytes32(uint256(uint8(sigCopy[29])) << 16);
        r |= bytes32(uint256(uint8(sigCopy[30])) << 8);
        r |= bytes32(uint256(uint8(sigCopy[31])));
        
        // Extract s (bytes 32-63)
        s = bytes32(uint256(uint8(sigCopy[32])) << 248);
        s |= bytes32(uint256(uint8(sigCopy[33])) << 240);
        s |= bytes32(uint256(uint8(sigCopy[34])) << 232);
        s |= bytes32(uint256(uint8(sigCopy[35])) << 224);
        s |= bytes32(uint256(uint8(sigCopy[36])) << 216);
        s |= bytes32(uint256(uint8(sigCopy[37])) << 208);
        s |= bytes32(uint256(uint8(sigCopy[38])) << 200);
        s |= bytes32(uint256(uint8(sigCopy[39])) << 192);
        s |= bytes32(uint256(uint8(sigCopy[40])) << 184);
        s |= bytes32(uint256(uint8(sigCopy[41])) << 176);
        s |= bytes32(uint256(uint8(sigCopy[42])) << 168);
        s |= bytes32(uint256(uint8(sigCopy[43])) << 160);
        s |= bytes32(uint256(uint8(sigCopy[44])) << 152);
        s |= bytes32(uint256(uint8(sigCopy[45])) << 144);
        s |= bytes32(uint256(uint8(sigCopy[46])) << 136);
        s |= bytes32(uint256(uint8(sigCopy[47])) << 128);
        s |= bytes32(uint256(uint8(sigCopy[48])) << 120);
        s |= bytes32(uint256(uint8(sigCopy[49])) << 112);
        s |= bytes32(uint256(uint8(sigCopy[50])) << 104);
        s |= bytes32(uint256(uint8(sigCopy[51])) << 96);
        s |= bytes32(uint256(uint8(sigCopy[52])) << 88);
        s |= bytes32(uint256(uint8(sigCopy[53])) << 80);
        s |= bytes32(uint256(uint8(sigCopy[54])) << 72);
        s |= bytes32(uint256(uint8(sigCopy[55])) << 64);
        s |= bytes32(uint256(uint8(sigCopy[56])) << 56);
        s |= bytes32(uint256(uint8(sigCopy[57])) << 48);
        s |= bytes32(uint256(uint8(sigCopy[58])) << 40);
        s |= bytes32(uint256(uint8(sigCopy[59])) << 32);
        s |= bytes32(uint256(uint8(sigCopy[60])) << 24);
        s |= bytes32(uint256(uint8(sigCopy[61])) << 16);
        s |= bytes32(uint256(uint8(sigCopy[62])) << 8);
        s |= bytes32(uint256(uint8(sigCopy[63])));
        
        // Extract v (byte 64)
        v = uint8(sigCopy[64]);
        
        // implicitly return (r, s, v)
    }
}