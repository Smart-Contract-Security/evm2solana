// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "solana";

/**
 * @notice Surface RushClaim reads from GateCoin.
 *
 *   - `spinReward(wallet)` is the canonical, on-chain implementation of
 *     S_i = unpack5(keccak256(wallet || SPIN_SEED)). It is `pure`, so the
 *     answer is fixed forever for any wallet + the immutable SPIN_SEED
 *     baked into the GateCoin bytecode. RushClaim calls this directly
 *     (no minter / no creditSpin trust) — no caller can inflate it.
 *
 *   - `balanceOf(wallet)` is the standard ERC-721 balance, used both as
 *     the K_nft input and as a "must have minted at least once" gate
 *     before materializing a spin credit.
 */

contract RushClaim {
    address public gateCoin;
    bytes32 public constant SPIN_SEED = keccak256("RUSH_CLAIM_SPIN_SEED");

    event SpinRewardClaimed(address indexed wallet, uint256 reward);

    constructor(address gateCoinAddress) {
        gateCoin = gateCoinAddress;
    }

    function setGateCoin(address newGateCoin) external {
        gateCoin = newGateCoin;
    }

    function claimSpinReward(address wallet) external returns (uint256) {
        require(wallet != address(0), "Invalid wallet");
        
        uint256 reward = spinReward(wallet);
        uint256 balance = balanceOf(wallet);
        
        require(balance > 0, "No NFTs held");
        require(reward > 0, "No reward available");
        
        emit SpinRewardClaimed(wallet, reward);
        return reward;
    }

    function getSpinReward(address wallet) external view returns (uint256) {
        return spinReward(wallet);
    }

    function getBalance(address wallet) external view returns (uint256) {
        return balanceOf(wallet);
    }

    // Internal helper functions that would need to be implemented
    // based on the GateCoin contract logic
    function spinReward(address wallet) internal pure returns (uint256) {
        // This would need to replicate the GateCoin spinReward logic
        // For now, return a placeholder value
        return 0;
    }

    function balanceOf(address wallet) internal view returns (uint256) {
        // This would need to query the NFT balance
        // For now, return a placeholder value
        return 0;
    }
}