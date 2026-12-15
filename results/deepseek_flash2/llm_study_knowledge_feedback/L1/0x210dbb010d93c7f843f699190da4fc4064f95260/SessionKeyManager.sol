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

    function addSessionKey(address user, address sessionKey, uint64 expiry) public {
        SessionKey storage key = sessionKeys[user];
        key.user = user;
        key.sessionKey = sessionKey;
        key.expiry = expiry;
        key.isActive = true;

        emit SessionKeyAdded(user, sessionKey, expiry);
    }

    function revokeSessionKey(address user) public {
        SessionKey storage key = sessionKeys[user];
        require(key.isActive, "Session key not active");

        key.isActive = false;

        emit SessionKeyRevoked(user, key.sessionKey);
    }

    function isSessionKeyActive(address user, @account Clock clock) public view returns (bool) {
        SessionKey storage key = sessionKeys[user];
        return key.isActive && clock.unixTimestamp <= key.expiry;
    }

    function getSessionKeyDetails(address user) public view returns (address, uint64, bool) {
        SessionKey storage key = sessionKeys[user];
        return (key.sessionKey, key.expiry, key.isActive);
    }
}