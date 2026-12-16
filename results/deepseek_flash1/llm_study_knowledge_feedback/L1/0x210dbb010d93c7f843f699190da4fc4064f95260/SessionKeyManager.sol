// SPDX-License-Identifier: GPL-3.0
// OneBalance Session Key Manager Contract
// Part of the OneBalance Framework for managing session keys

import "solana";

contract SessionKeyManager {

    struct SessionKey {
        address user;
        address sessionKey;
        uint64 expiry;
        bool isActive;
    }
    
    mapping(address => SessionKey) private sessionKeys;
    
    event SessionKeyAdded(address indexed user, address sessionKey, uint64 expiry);
    event SessionKeyRevoked(address indexed user, address sessionKey);

    function addSessionKey(address signer, address sessionKey, uint64 expiry) public {
        SessionKey storage key = sessionKeys[signer];
        key.user = signer;
        key.sessionKey = sessionKey;
        key.expiry = expiry;
        key.isActive = true;

        emit SessionKeyAdded(signer, sessionKey, expiry);
    }

    function revokeSessionKey(address signer) public {
        SessionKey storage key = sessionKeys[signer];
        require(key.isActive, "Session key not active");

        key.isActive = false;

        emit SessionKeyRevoked(signer, key.sessionKey);
    }

    function isSessionKeyActive(address user, address clockAccount) public view returns (bool) {
        SessionKey storage key = sessionKeys[user];
        AccountInfo clockInfo = AccountInfo(clockAccount);
        uint64 currentTime = clockInfo.clock.unixTimestamp;
        return key.isActive && currentTime <= key.expiry;
    }

    function getSessionKeyDetails(address user) public view returns (address, uint64, bool) {
        SessionKey storage key = sessionKeys[user];
        return (key.sessionKey, key.expiry, key.isActive);
    }
}