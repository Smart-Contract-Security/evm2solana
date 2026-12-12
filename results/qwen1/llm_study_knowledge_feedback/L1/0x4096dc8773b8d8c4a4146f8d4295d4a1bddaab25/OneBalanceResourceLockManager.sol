import 'solana';

@program_id("OneBa1anceResourceLockManager111111111111111111")
contract OneBalanceResourceLockManager {
    
    struct ResourceLock {
        address owner;
        uint64 amount;
        bytes32 conditions;
        uint64 expiry;
        bool fulfilled;
    }
    
    mapping(bytes32 => ResourceLock) private resourceLocks;
    
    event ResourceLockCreated(address owner, bytes32 lockId, uint64 amount, bytes32 conditions, uint64 expiry);
    event ResourceLockFulfilled(address owner, bytes32 lockId);

    @mutableSigner(sender)
    function createResourceLock(uint64 amount, bytes32 conditions, uint64 expiry) external returns (bytes32) {
        bytes32 lockId = sha256(abi.encodePacked(sender.key, amount, conditions, expiry, block.timestamp));
        
        ResourceLock storage newLock = resourceLocks[lockId];
        newLock.owner = sender.key;
        newLock.amount = amount;
        newLock.conditions = conditions;
        newLock.expiry = expiry;
        newLock.fulfilled = false;
        
        emit ResourceLockCreated(sender.key, lockId, amount, conditions, expiry);
        return lockId;
    }

    @mutableSigner(sender)
    function fulfillResourceLock(bytes32 lockId, bytes32 proof) external {
        ResourceLock storage lock = resourceLocks[lockId];
        require(lock.owner == sender.key);
        require(!lock.fulfilled);
        require(block.timestamp <= lock.expiry);

        require(validateProof(proof));

        lock.fulfilled = true;
        
        emit ResourceLockFulfilled(lock.owner, lockId);
    }

    function getLockDetails(bytes32 lockId) external view returns (address, uint64, bytes32, uint64, bool) {
        ResourceLock storage lock = resourceLocks[lockId];
        return (lock.owner, lock.amount, lock.conditions, lock.expiry, lock.fulfilled);
    }

    function validateProof(bytes32 proof) internal pure returns (bool) {
        return proof != bytes32(0);
    }
}