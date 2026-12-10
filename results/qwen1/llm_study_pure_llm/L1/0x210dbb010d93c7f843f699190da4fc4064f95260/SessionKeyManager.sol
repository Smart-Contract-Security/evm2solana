// SPDX-License-Identifier: GPL-3.0
// OneBalance Session Key Manager Contract
// Part of the OneBalance Framework for managing session keys
pragma solidity ^0.8.0;

@program_id("SessionKeyManager111111111111111111111111111")
contract SessionKeyManager {

    struct SessionKey {
        address user;
        address sessionKey;
        uint64 expiry;
        bool isActive;
    }

    @payer(payer)
    constructor() {}

    mapping(address => SessionKey) private sessionKeys;

    event SessionKeyAdded(address indexed user, address sessionKey, uint64 expiry);
    event SessionKeyRevoked(address indexed user, address sessionKey);

    function addSessionKey(address sessionKey, uint64 expiry) public {
        SessionKey storage key = sessionKeys[msg.sender];
        key.user = msg.sender;
        key.sessionKey = sessionKey;
        key.expiry = expiry;
        key.isActive = true;

        emit SessionKeyAdded(msg.sender, sessionKey, expiry);
    }

    function revokeSessionKey() public {
        SessionKey storage key = sessionKeys[msg.sender];
        require(key.isActive, "Session key not active");

        key.isActive = false;

        emit SessionKeyRevoked(msg.sender, key.sessionKey);
    }

    function isSessionKeyActive(address user) public view returns (bool) {
        SessionKey storage key = sessionKeys[user];
        return key.isActive && block.timestamp <= key.expiry;
    }

    function getSessionKeyDetails(address user) public view returns (address, uint64, bool) {
        SessionKey storage key = sessionKeys[user];
        return (key.sessionKey, key.expiry, key.isActive);
    }
}