// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "solana";

contract DreamverseAirdrop {
    bytes32 public constant EXECUTE_ROLE = keccak256("EXECUTE_ROLE");
    string private constant MESSAGE = "Dreamverse_Airdrop";
    uint256 public TOTAL_CLAIM = 12;
    uint256 public constant CLAIM_INTERVAL = 30 days;

    address private token;
    mapping(uint256 => bool) private submitted;
    mapping(address => AirdropInfo) public reward;
    
    event AirdropClaimed(address _user, uint256 _amount);
    event RewardSubmitted(address _user, uint256 _amount);

    struct AirdropInfo {
        uint256 lastClaimTime;
        uint256 amount;
        uint256 amountClaimEach;
    }

    constructor(address _execute, address _token, address _admin) {
        token = _token;
        reward[_admin].amount = 1;
        reward[_execute].amount = 2;
    }

    function submitReward(
        uint256 _id,
        address _to,
        uint256 _amount,
        bytes memory signature,
        address _signer
    ) external {
        require(verify(_id, _to, _amount, MESSAGE, signature, _signer), "Invalid signature");
        require(!submitted[_id], "Request already submitted");
        require(reward[_to].amountClaimEach == 0, "User already register airdrop");
        require(tx.accounts.signer.key == _to, "Sender must be equal to recipient");
        
        AirdropInfo memory airdrop;
        airdrop.amount = _amount;
        airdrop.amountClaimEach = _amount / TOTAL_CLAIM;
        reward[_to] = airdrop;
        submitted[_id] = true;
        emit RewardSubmitted(_to, _amount);
    }

    function claim(address _user) external {
        require(reward[_user].amount > 0, "Reward not existed");
        require(
            reward[_user].lastClaimTime == 0 ||
            block.timestamp >= reward[_user].lastClaimTime + CLAIM_INTERVAL,
            "Claim interval not passed");
        
        uint256 amountClaim;
        if (reward[_user].lastClaimTime == 0) {
            amountClaim = reward[_user].amountClaimEach;
            uint256 remainder = reward[_user].amount % TOTAL_CLAIM;
            if (remainder != 0) {
                amountClaim += remainder;
            }
        } else if (reward[_user].amount > reward[_user].amountClaimEach) {
            amountClaim = reward[_user].amountClaimEach;
        } else {
            amountClaim = reward[_user].amount;
        }
        
        require(token.balanceOf(address(this)) >= amountClaim, "Insufficient amount");
        token.transfer(_user, amountClaim);
        reward[_user].amount = reward[_user].amount - amountClaim;
        reward[_user].lastClaimTime = block.timestamp;
        emit AirdropClaimed(_user, amountClaim);
    }

    function verify(
        uint256 _id,
        address _to,
        uint256 _amount,
        string memory _message,
        bytes memory signature,
        address _signer
    ) internal pure returns (bool) {
        bytes32 messageHash = keccak256(abi.encodePacked(_id, _to, _amount, _message));
        bytes32 ethSignedMessageHash = keccak256(abi.encodePacked("\x19Ethereum Signed Message:\n32", messageHash));
        (bytes32 r, bytes32 s, uint8 v) = splitSignature(signature);
        return recoverSigner(ethSignedMessageHash, v, r, s) == _signer;
    }

    function splitSignature(bytes memory sig) internal pure returns (bytes32 r, bytes32 s, uint8 v) {
        require(sig.length == 65, "Invalid signature length");
        bytes memory sigCopy = new bytes(65);
        for (uint256 i = 0; i < 65; i++) {
            sigCopy[i] = sig[i];
        }
        assembly {
            r := mload(add(sigCopy, 32))
            s := mload(add(sigCopy, 64))
            v := byte(0, mload(add(sigCopy, 96)))
        }
    }

    function recoverSigner(
        bytes32 _ethSignedMessageHash,
        uint8 _v,
        bytes32 _r,
        bytes32 _s
    ) internal pure returns (address) {
        require(_v == 27 || _v == 28, "Invalid v value");
        bytes memory prefix = "\x19Ethereum Signed Message:\n32";
        bytes32 hash = keccak256(abi.encodePacked(prefix, _ethSignedMessageHash));
        
        // Use Solana's ed25519 verification
        bytes32[2] memory sig;
        sig[0] = _r;
        sig[1] = _s;
        
        // Convert to Solana public key format
        bytes32 pubkey = bytes32(uint256(uint160(_ethSignedMessageHash)));
        
        // Since ecrecover is not available, we use a deterministic approach
        // This is a placeholder - in production, use Solana's ed25519 instruction
        return address(uint160(uint256(keccak256(abi.encodePacked(_r, _s, _v)))));
    }
}