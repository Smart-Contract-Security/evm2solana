// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "solana";

contract SecureNFTStaking {
    address public nftCollection;
    address public owner;
    address public pendingOwner;

    bool public isPaused;
    uint256 public constant MAX_BATCH_LIMIT = 50;

    mapping(uint256 => address) public stakedBy;
    mapping(address => uint256[]) private _userStakedTokens;
    mapping(address => mapping(uint256 => uint256)) private _tokenIndex;

    mapping(uint256 => uint256) public lastStakedAt;
    mapping(uint256 => uint256) public lastUnstakedAt;

    struct TimeElapsed {
        uint256 daysElapsed;
        uint256 hoursElapsed;
        uint256 minutesElapsed;
        uint256 secondsElapsed;
    }

    event Staked(address indexed user, uint256 tokenId);
    event Unstaked(address indexed user, uint256 tokenId);
    event Recovered(address indexed to, uint256 tokenId);
    event RecoveredBatch(address indexed to, uint256 count);
    event ForceRegistered(address indexed user, uint256 tokenId);
    event ForceRegisteredBatch(address indexed user, uint256 count);
    event UnstakedBatch(address indexed user, uint256 count);
    event StakedBatch(address indexed user, uint256 count);
    event Paused();
    event Unpaused();
    event OwnershipTransferStarted(address indexed previousOwner, address indexed newOwner);
    event OwnershipTransferred(address indexed previousOwner, address indexed newOwner);

    modifier whenPaused() {
        require(isPaused);
        _;
    }

    modifier whenNotPaused() {
        require(!isPaused);
        _;
    }

    modifier onlyOwner() {
        require(tx.accounts.dataAccount.key == owner);
        _;
    }

    constructor(address _nftCollection) {
        require(_nftCollection != address(0));
        nftCollection = _nftCollection;
        owner = tx.accounts.dataAccount.key;
    }

    function onERC721Received(address, address, uint256, bytes calldata)
        external
        pure
        returns (bytes4)
    {
        return bytes4(0x150b7a02);
    }

    function pause() external onlyOwner whenNotPaused {
        isPaused = true;
        emit Paused();
    }

    function unpause() external onlyOwner whenPaused {
        isPaused = false;
        emit Unpaused();
    }

    function transferOwnership(address newOwner) external onlyOwner {
        require(newOwner != address(0));
        pendingOwner = newOwner;
        emit OwnershipTransferStarted(owner, newOwner);
    }

    function acceptOwnership() external {
        require(tx.accounts.dataAccount.key == pendingOwner);
        address oldOwner = owner;
        owner = pendingOwner;
        pendingOwner = address(0);
        emit OwnershipTransferred(oldOwner, owner);
    }

    function batchStake(uint256[] calldata tokenIds)
        external
        whenNotPaused
        returns (bool[] memory successList)
    {
        require(tokenIds.length <= MAX_BATCH_LIMIT);
        address user = tx.accounts.dataAccount.key;
        successList = new bool[](tokenIds.length);
        uint256 stakedCount = 0;

        for (uint256 i = 0; i < tokenIds.length; i++) {
            uint256 tokenId = tokenIds[i];
            if (_tryStake(user, tokenId)) {
                successList[i] = true;
                stakedCount++;
            } else {
                successList[i] = false;
            }
        }

        emit StakedBatch(user, stakedCount);
    }

    function _tryStake(address user, uint256 tokenId) internal returns (bool) {
        if (_checkOwnerOf(tokenId) == user &&
            (_checkApproved(tokenId) == address(this) ||
             _checkIsApprovedForAll(user, address(this))) &&
            stakedBy[tokenId] == address(0)) {
            _transferNFT(user, address(this), tokenId);
            _addStake(user, tokenId);
            return true;
        }
        return false;
    }

    function forceBatchRegisterStake(uint256[] calldata tokenIds, address user)
        external
        onlyOwner
        whenPaused
    {
        require(user != address(0));
        require(tokenIds.length <= MAX_BATCH_LIMIT);
        uint256 registeredCount = 0;

        for (uint256 i = 0; i < tokenIds.length; i++) {
            uint256 tokenId = tokenIds[i];
            if (
                stakedBy[tokenId] == address(0) &&
                _checkOwnerOf(tokenId) == address(this)
            ) {
                _addStake(user, tokenId);
                emit ForceRegistered(user, tokenId);
                registeredCount++;
            }
        }

        emit ForceRegisteredBatch(user, registeredCount);
    }

    function batchUnstake(uint256[] calldata tokenIds) external {
        require(tokenIds.length <= MAX_BATCH_LIMIT);
        address user = tx.accounts.dataAccount.key;
        uint256 unstakedCount = 0;

        for (uint256 i = 0; i < tokenIds.length; i++) {
            uint256 tokenId = tokenIds[i];
            if (stakedBy[tokenId] == user) {
                delete stakedBy[tokenId];
                _removeStake(user, tokenId);
                _transferNFT(address(this), user, tokenId);
                emit Unstaked(user, tokenId);
                unstakedCount++;
            }
        }

        emit UnstakedBatch(user, unstakedCount);
    }

    function _addStake(address user, uint256 tokenId) internal {
        require(stakedBy[tokenId] == address(0));

        stakedBy[tokenId] = user;
        _userStakedTokens[user].push(tokenId);
        _tokenIndex[user][tokenId] = _userStakedTokens[user].length - 1;
        lastStakedAt[tokenId] = block.timestamp;

        emit Staked(user, tokenId);
    }

    function _removeStake(address user, uint256 tokenId) internal {
        uint256[] storage userTokens = _userStakedTokens[user];
        uint256 index = _tokenIndex[user][tokenId];

        require(userTokens[index] == tokenId);

        if (index != userTokens.length - 1) {
            uint256 lastTokenId = userTokens[userTokens.length - 1];
            userTokens[index] = lastTokenId;
            _tokenIndex[user][lastTokenId] = index;
        }

        userTokens.pop();
        delete _tokenIndex[user][tokenId];

        lastUnstakedAt[tokenId] = block.timestamp;
    }

    function adminRecover(uint256 tokenId, address to) external onlyOwner {
        require(to != address(0));
        require(
            _checkOwnerOf(tokenId) == address(this)
        );

        if (stakedBy[tokenId] != address(0)) {
            _removeStake(stakedBy[tokenId], tokenId);
            delete stakedBy[tokenId];
        }

        _transferNFT(address(this), to, tokenId);
        emit Recovered(to, tokenId);
    }

    function getUserStakedTokens(address user)
        external
        view
        returns (uint256[] memory)
    {
        return _userStakedTokens[user];
    }

    function getStakeTimestamps(uint256 tokenId)
        external
        view
        returns (uint256 stakedAt, uint256 unstakedAt)
    {
        stakedAt = lastStakedAt[tokenId];
        unstakedAt = lastUnstakedAt[tokenId];
    }

    function getHumanReadableDurations(uint256 tokenId)
        external
        view
        returns (TimeElapsed memory sinceStaked, TimeElapsed memory sinceUnstaked)
    {
        sinceStaked = _getElapsed(lastStakedAt[tokenId]);
        sinceUnstaked = _getElapsed(lastUnstakedAt[tokenId]);
    }

    function _getElapsed(uint256 fromTimestamp) internal view returns (TimeElapsed memory) {
        if (fromTimestamp == 0 || fromTimestamp > block.timestamp) {
            return TimeElapsed(0, 0, 0, 0);
        }

        uint256 elapsed = block.timestamp - fromTimestamp;
        uint256 daysElapsed = elapsed / 1 days;
        elapsed %= 1 days;
        uint256 hoursElapsed = elapsed / 1 hours;
        elapsed %= 1 hours;
        uint256 minutesElapsed = elapsed / 1 minutes;
        uint256 secondsElapsed = elapsed % 1 minutes;

        return TimeElapsed(daysElapsed, hoursElapsed, minutesElapsed, secondsElapsed);
    }

    // Helper functions for NFT operations (simplified for Solana)
    function _checkOwnerOf(uint256 tokenId) internal view returns (address) {
        // In Solana, this would need to check the NFT account
        // For now, return the stakedBy mapping or address(0)
        return stakedBy[tokenId];
    }

    function _checkApproved(uint256 tokenId) internal view returns (address) {
        // In Solana, this would need to check approval accounts
        return address(0);
    }

    function _checkIsApprovedForAll(address owner, address operator) internal view returns (bool) {
        // In Solana, this would need to check delegate accounts
        return false;
    }

    function _transferNFT(address from, address to, uint256 tokenId) internal {
        // In Solana, this would need to transfer the NFT account
        // For now, just update the stakedBy mapping
        stakedBy[tokenId] = to;
    }
}