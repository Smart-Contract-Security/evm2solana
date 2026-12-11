// SPDX-License-Identifier: GPL-3.0
pragma solidity ^0.8.0;

@program_id("SessionKeyManager111111111111111111111111111")
contract SessionKeyManager {

    struct SessionKey {
        address user;
        address sessionKey;
        uint256 expiry;
        bool isActive;
    }
    
    mapping(address => SessionKey) private sessionKeys;
    
    event SessionKeyAdded(address indexed user, address sessionKey, uint256 expiry);
    event SessionKeyRevoked(address indexed user, address sessionKey);

    @payer(payer)
    function addSessionKey(address payer, address sessionKey, uint256 expiry) public {
        address sender = payer;
        SessionKey storage key = sessionKeys[sender];
        key.user = sender;
        key.sessionKey = sessionKey;
        key.expiry = expiry;
        key.isActive = true;

        emit SessionKeyAdded(sender, sessionKey, expiry);
    }

    function revokeSessionKey(address sender) public {
        SessionKey storage key = sessionKeys[sender];
        require(key.isActive, "Session key not active");

        key.isActive = false;

        emit SessionKeyRevoked(sender, key.sessionKey);
    }

    function isSessionKeyActive(address user) public view returns (bool) {
        SessionKey storage key = sessionKeys[user];
        return key.isActive && block.timestamp <= key.expiry;
    }

    function getSessionKeyDetails(address user) public view returns (address, uint256, bool) {
        SessionKey storage key = sessionKeys[user];
        return (key.sessionKey, key.expiry, key.isActive);
    }
}