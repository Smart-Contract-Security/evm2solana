// SPDX-License-Identifier: GPL-3.0
// OneBalance Resource Lock Manager Contract
// Part of the OneBalance Framework for managing resource locks

import "solana";

contract OneBalanceResourceLockManager {
    
    struct ResourceLock {
        address owner;
        uint64 amount;
        bytes32 conditions;
        uint64 expiry;
        bool fulfilled;
    }
    
    mapping(bytes32 => ResourceLock) private resourceLocks;
    
    event ResourceLockCreated(address indexed owner, bytes32 lockId, uint64 amount, bytes32 conditions, uint64 expiry);
    event ResourceLockFulfilled(address indexed owner, bytes32 lockId);

    function createResourceLock(@mutableSigner address owner, uint64 amount, bytes32 conditions, uint64 expiry) public returns (bytes32) {
        bytes32 lockId = sha256(abi.encodePacked(owner, amount, conditions, expiry, @timestamp));
        
        ResourceLock storage newLock = resourceLocks[lockId];
        newLock.owner = owner;
        newLock.amount = amount;
        newLock.conditions = conditions;
        newLock.expiry = expiry;
        newLock.fulfilled = false;
        
        emit ResourceLockCreated(owner, lockId, amount, conditions, expiry);
        return lockId;
    }

    function fulfillResourceLock(@mutableSigner address owner, bytes32 lockId, bytes32 proof) public {
        ResourceLock storage lock = resourceLocks[lockId];
        require(lock.owner == owner, "Only the owner can fulfill the lock");
        require(!lock.fulfilled, "Lock already fulfilled");
        require(@timestamp <= lock.expiry, "Lock expired");

        require(validateProof(proof), "Invalid proof");

        lock.fulfilled = true;
        
        emit ResourceLockFulfilled(lock.owner, lockId);
    }

    function getLockDetails(bytes32 lockId) public view returns (address, uint64, bytes32, uint64, bool) {
        ResourceLock storage lock = resourceLocks[lockId];
        return (lock.owner, lock.amount, lock.conditions, lock.expiry, lock.fulfilled);
    }

    function validateProof(bytes32 proof) internal pure returns (bool) {
        return proof != bytes32(0);
    }
}