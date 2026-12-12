import 'solana';

@program_id("SessionKeyManager1111111111111111111111111")
contract SessionKeyManager {

    struct SessionKey {
        address user;
        address sessionKey;
        uint64 expiry;
        bool isActive;
    }
    
    mapping(address => SessionKey) private sessionKeys;
    
    event SessionKeyAdded(address user, address sessionKey, uint64 expiry);
    event SessionKeyRevoked(address user, address sessionKey);

    @mutableSigner(signer)
    function addSessionKey(address sessionKey, uint64 expiry) external {
        AccountInfo signer = tx.accounts.signer;
        address sender = signer.key;
        SessionKey storage key = sessionKeys[sender];
        key.user = sender;
        key.sessionKey = sessionKey;
        key.expiry = expiry;
        key.isActive = true;

        emit SessionKeyAdded(sender, sessionKey, expiry);
    }

    @mutableSigner(signer)
    function revokeSessionKey() external {
        AccountInfo signer = tx.accounts.signer;
        address sender = signer.key;
        SessionKey storage key = sessionKeys[sender];
        require(key.isActive);

        key.isActive = false;

        emit SessionKeyRevoked(sender, key.sessionKey);
    }

    @account(clockAccount)
    function isSessionKeyActive(address user) external view returns (bool) {
        SessionKey storage key = sessionKeys[user];
        SolClock clock = get_clock(tx.accounts.clockAccount);
        return key.isActive && uint64(clock.unix_timestamp) <= key.expiry;
    }

    function getSessionKeyDetails(address user) external view returns (address, uint64, bool) {
        SessionKey storage key = sessionKeys[user];
        return (key.sessionKey, key.expiry, key.isActive);
    }
}