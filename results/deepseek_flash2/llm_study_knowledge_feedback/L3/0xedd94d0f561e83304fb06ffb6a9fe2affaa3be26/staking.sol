// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "solana";

contract SecureNFTStaking {
    address public nftCollection;
    bool public isPaused;
    uint64 public constant MAX_BATCH_LIMIT = 50;

    mapping(uint64 => address) public stakedBy;
    mapping(address => uint64[]) private _userStakedTokens;
    mapping(address => mapping(uint64 => uint64)) private _tokenIndex;

    mapping(uint64 => uint64) public lastStakedAt;
    mapping(uint64 => uint64) public lastUnstakedAt;

    address public owner;
    address public pendingOwner;

    struct TimeElapsed {
        uint64 daysElapsed;
        uint64 hoursElapsed;
        uint64 minutesElapsed;
        uint64 secondsElapsed;
    }

    event Staked(address indexed user, uint64 tokenId);
    event Unstaked(address indexed user, uint64 tokenId);
    event Recovered(address indexed to, uint64 tokenId);
    event RecoveredBatch(address indexed to, uint64 count);
    event ForceRegistered(address indexed user, uint64 tokenId);
    event ForceRegisteredBatch(address indexed user, uint64 count);
    event UnstakedBatch(address indexed user, uint64 count);
    event StakedBatch(address indexed user, uint64 count);
    event Paused();
    event Unpaused();

    modifier whenPaused() {
        require(isPaused, "Contract is not paused");
        _;
    }

    modifier whenNotPaused() {
        require(!isPaused, "Contract is paused");
        _;
    }

    modifier onlyOwner() {
        require(tx.accounts.signer.key == owner, "Not owner");
        _;
    }

    constructor(address _nftCollection, address _owner) {
        require(_nftCollection != address(0), "Invalid collection");
        nftCollection = _nftCollection;
        owner = _owner;
    }

    function onERC721Received(address, address, uint64, bytes calldata)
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

    function batchStake(uint64[] calldata tokenIds)
        external
        whenNotPaused
        returns (bool[] memory successList)
    {
        require(tokenIds.length <= MAX_BATCH_LIMIT, "Batch too large");
        address user = tx.accounts.signer.key;
        successList = new bool[](tokenIds.length);
        uint64 stakedCount = 0;

        for (uint64 i = 0; i < tokenIds.length; i++) {
            uint64 tokenId = tokenIds[i];
            if (_tryStake(user, tokenId)) {
                successList[i] = true;
                stakedCount++;
            } else {
                successList[i] = false;
            }
        }

        emit StakedBatch(user, stakedCount);
    }

    function _tryStake(address user, uint64 tokenId) internal returns (bool) {
        if (stakedBy[tokenId] != address(0)) {
            return false;
        }
        
        // Check ownership and approval
        if (nftCollection.ownerOf(tokenId) != user) {
            return false;
        }
        
        if (nftCollection.getApproved(tokenId) != address(this) &&
            !nftCollection.isApprovedForAll(user, address(this))) {
            return false;
        }
        
        nftCollection.safeTransferFrom(user, address(this), tokenId);
        _addStake(user, tokenId);
        return true;
    }

    function forceBatchRegisterStake(uint64[] calldata tokenIds, address user)
        external
        onlyOwner
        whenPaused
    {
        require(user != address(0), "Invalid user");
        require(tokenIds.length <= MAX_BATCH_LIMIT, "Batch too large");
        uint64 registeredCount = 0;

        for (uint64 i = 0; i < tokenIds.length; i++) {
            uint64 tokenId = tokenIds[i];
            if (
                stakedBy[tokenId] == address(0) &&
                nftCollection.ownerOf(tokenId) == address(this)
            ) {
                _addStake(user, tokenId);
                emit ForceRegistered(user, tokenId);
                registeredCount++;
            }
        }

        emit ForceRegisteredBatch(user, registeredCount);
    }

    function batchUnstake(uint64[] calldata tokenIds) external {
        require(tokenIds.length <= MAX_BATCH_LIMIT, "Batch too large");
        address user = tx.accounts.signer.key;
        uint64 unstakedCount = 0;

        for (uint64 i = 0; i < tokenIds.length; i++) {
            uint64 tokenId = tokenIds[i];
            if (stakedBy[tokenId] == user) {
                delete stakedBy[tokenId];
                _removeStake(user, tokenId);
                nftCollection.safeTransferFrom(address(this), user, tokenId);
                emit Unstaked(user, tokenId);
                unstakedCount++;
            }
        }

        emit UnstakedBatch(user, unstakedCount);
    }

    function _addStake(address user, uint64 tokenId) internal {
        require(stakedBy[tokenId] == address(0), "Already staked");

        stakedBy[tokenId] = user;
        _userStakedTokens[user].push(tokenId);
        _tokenIndex[user][tokenId] = _userStakedTokens[user].length - 1;
        lastStakedAt[tokenId] = block.timestamp;

        emit Staked(user, tokenId);
    }

    function _removeStake(address user, uint64 tokenId) internal {
        uint64[] storage userTokens = _userStakedTokens[user];
        uint64 index = _tokenIndex[user][tokenId];

        require(userTokens[index] == tokenId, "Invalid token");

        if (index != userTokens.length - 1) {
            uint64 lastTokenId = userTokens[userTokens.length - 1];
            userTokens[index] = lastTokenId;
            _tokenIndex[user][lastTokenId] = index;
        }

        userTokens.pop();
        delete _tokenIndex[user][tokenId];

        lastUnstakedAt[tokenId] = block.timestamp;
    }

    function adminRecover(uint64 tokenId, address to) external onlyOwner {
        require(to != address(0), "Invalid recipient");
        require(
            nftCollection.ownerOf(tokenId) == address(this),
            "Not owner"
        );

        if (stakedBy[tokenId] != address(0)) {
            _removeStake(stakedBy[tokenId], tokenId);
            delete stakedBy[tokenId];
        }

        nftCollection.safeTransferFrom(address(this), to, tokenId);
        emit Recovered(to, tokenId);
    }

    function getUserStakedTokens(address user)
        external
        view
        returns (uint64[] memory)
    {
        return _userStakedTokens[user];
    }

    function getStakeTimestamps(uint64 tokenId)
        external
        view
        returns (uint64 stakedAt, uint64 unstakedAt)
    {
        stakedAt = lastStakedAt[tokenId];
        unstakedAt = lastUnstakedAt[tokenId];
    }

    function getHumanReadableDurations(uint64 tokenId)
        external
        view
        returns (TimeElapsed memory sinceStaked, TimeElapsed memory sinceUnstaked)
    {
        sinceStaked = _getElapsed(lastStakedAt[tokenId]);
        sinceUnstaked = _getElapsed(lastUnstakedAt[tokenId]);
    }

    function _getElapsed(uint64 fromTimestamp) internal view returns (TimeElapsed memory) {
        if (fromTimestamp == 0 || fromTimestamp > block.timestamp) {
            return TimeElapsed(0, 0, 0, 0);
        }

        uint64 elapsed = block.timestamp - fromTimestamp;
        uint64 daysElapsed = elapsed / 86400;
        elapsed %= 86400;
        uint64 hoursElapsed = elapsed / 3600;
        elapsed %= 3600;
        uint64 minutesElapsed = elapsed / 60;
        uint64 secondsElapsed = elapsed % 60;

        return TimeElapsed(daysElapsed, hoursElapsed, minutesElapsed, secondsElapsed);
    }

    // Ownable2Step functions
    function transferOwnership(address newOwner) external onlyOwner {
        require(newOwner != address(0), "Invalid owner");
        pendingOwner = newOwner;
    }

    function acceptOwnership() external {
        require(tx.accounts.signer.key == pendingOwner, "Not pending owner");
        owner = pendingOwner;
        pendingOwner = address(0);
    }
}