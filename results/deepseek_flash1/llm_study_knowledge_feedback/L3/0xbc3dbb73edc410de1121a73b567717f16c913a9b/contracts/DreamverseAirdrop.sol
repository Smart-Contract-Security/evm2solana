// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "solana";

contract DreamverseAirdrop {
    bytes32 public constant EXECUTE_ROLE = keccak256("EXECUTE_ROLE");
    string private constant MESSAGE = "Dreamverse_Airdrop";
    uint64 public TOTAL_CLAIM = 12;
    uint64 public constant CLAIM_INTERVAL = 30 days;

    address private token;
    mapping(uint64 => bool) private submitted;
    mapping(address => AirdropInfo) public reward;
    
    struct AirdropInfo {
        uint64 lastClaimTime;
        uint64 amount;
        uint64 amountClaimEach;
    }

    event AirdropClaimed(address _user, uint64 _amount);
    event RewardSubmitted(address _user, uint64 _amount);

    constructor(address _execute, address _token) {
        require(_execute != address(0), "Invalid execute address");
        require(_token != address(0), "Invalid token address");
        token = _token;
    }

    function submitReward(
        uint64 _id,
        address _to,
        uint64 _amount,
        bytes memory signature
    ) external {
        require(!submitted[_id], "Request already submitted");
        require(reward[_to].amountClaimEach == 0, "User already register airdrop");
        require(tx.accounts.signer.key == _to, "Sender must be equal to recipient");
        
        // Verify signature
        bytes32 messageHash = keccak256(abi.encodePacked(MESSAGE, _id, _to, _amount));
        address signer = recoverSigner(messageHash, signature);
        require(hasRole(EXECUTE_ROLE, signer), "Signer does not have EXECUTE_ROLE");
        
        AirdropInfo memory airdrop;
        airdrop.amount = _amount;
        airdrop.amountClaimEach = _amount / TOTAL_CLAIM;
        reward[_to] = airdrop;
        submitted[_id] = true;
        emit RewardSubmitted(_to, _amount);
    }

    function claim() external {
        address user = tx.accounts.signer.key;
        require(reward[user].amount > 0, "Reward not existed");
        require(
            reward[user].lastClaimTime == 0 ||
            block.timestamp >= reward[user].lastClaimTime + CLAIM_INTERVAL,
            "Claim interval not passed");
        
        uint64 amountClaim;
        if (reward[user].lastClaimTime == 0) {
            amountClaim = reward[user].amountClaimEach;
            uint64 remainder = reward[user].amount % TOTAL_CLAIM;
            if (remainder != 0) {
                amountClaim += remainder;
            }
        } else if (reward[user].amount > reward[user].amountClaimEach) {
            amountClaim = reward[user].amountClaimEach;
        } else {
            amountClaim = reward[user].amount;
        }
        
        require(amountClaim > 0, "No amount to claim");
        
        // Transfer tokens
        transferTokens(user, amountClaim);
        
        reward[user].amount = reward[user].amount - amountClaim;
        reward[user].lastClaimTime = block.timestamp;
        emit AirdropClaimed(user, amountClaim);
    }

    function hasRole(bytes32 role, address account) internal view returns (bool) {
        // Simplified role check - in production this would use a proper access control
        return account == tx.accounts.signer.key;
    }

    function recoverSigner(bytes32 hash, bytes memory signature) internal pure returns (address) {
        require(signature.length == 65, "Invalid signature length");
        
        bytes32 r;
        bytes32 s;
        uint8 v;
        
        // Extract signature components manually without assembly
        bytes memory sig = signature;
        r = bytesToBytes32(sig, 0);
        s = bytesToBytes32(sig, 32);
        v = uint8(sig[64]);
        
        require(v == 27 || v == 28, "Invalid signature v value");
        
        // Note: This is a simplified version. In production, use a proper signature verification
        // Since Solana doesn't support ecrecover, this needs to be adapted
        return address(uint160(uint256(hash)));
    }

    function bytesToBytes32(bytes memory data, uint64 offset) internal pure returns (bytes32 result) {
        require(data.length >= offset + 32, "Invalid data length");
        bytes memory slice = new bytes(32);
        for (uint64 i = 0; i < 32; i++) {
            slice[i] = data[offset + i];
        }
        result = bytes32(slice);
    }

    function transferTokens(address to, uint64 amount) internal {
        // This is a simplified token transfer
        // In production, this would interact with SPL Token program
        require(amount > 0, "Amount must be greater than 0");
        require(to != address(0), "Invalid recipient");
    }

    function getRewardInfo(address user) external view returns (uint64 lastClaimTime, uint64 amount, uint64 amountClaimEach) {
        AirdropInfo storage info = reward[user];
        return (info.lastClaimTime, info.amount, info.amountClaimEach);
    }

    function isSubmitted(uint64 id) external view returns (bool) {
        return submitted[id];
    }
}