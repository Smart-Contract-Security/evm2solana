// SPDX-License-Identifier: MIT

import "solana";

@program_id("SecNFTStak111111111111111111111111111111111")
contract SecureNFTStaking {
    address public nftCollection;
    address public owner;
    address public pendingOwner;
    bool public isPaused;
    uint64 public constant MAX_BATCH_LIMIT = 50;

    mapping(uint256 => address) public stakedBy;
    mapping(address => uint256[]) private _userStakedTokens;
    mapping(address => mapping(uint256 => uint256)) private _tokenIndex;

    mapping(uint256 => uint64) public lastStakedAt;
    mapping(uint256 => uint64) public lastUnstakedAt;

    struct TimeElapsed {
        uint64 daysElapsed;
        uint64 hoursElapsed;
        uint64 minutesElapsed;
        uint64 secondsElapsed;
    }

    event Staked(address user, uint256 tokenId);
    event Unstaked(address user, uint256 tokenId);
    event Recovered(address to, uint256 tokenId);
    event RecoveredBatch(address to, uint256 count);
    event ForceRegistered(address user, uint256 tokenId);
    event ForceRegisteredBatch(address user, uint256 count);
    event UnstakedBatch(address user, uint256 count);
    event StakedBatch(address user, uint256 count);
    event Paused();
    event Unpaused();

    modifier onlyOwner() {
        require(tx.accounts.payer.key == owner, "Not owner");
        _;
    }

    modifier whenPaused() {
        require(isPaused, "Contract not paused");
        _;
    }

    modifier whenNotPaused() {
        require(!isPaused, "Contract paused");
        _;
    }

    @payer(payerAcct)
    @space(1024)
    constructor(@mutableSigner payerAcct, address _nftCollection) {
        require(_nftCollection != address(0), "Invalid collection address");
        nftCollection = _nftCollection;
        owner = tx.accounts.payer.key;
    }

    function pause() external onlyOwner whenNotPaused {
        isPaused = true;
        emit Paused();
    }

    function unpause() external onlyOwner whenPaused {
        isPaused = false;
        emit Unpaused();
    }

    function batchStake(uint256[] calldata tokenIds)
        external
        whenNotPaused
        returns (bool[] memory successList)
    {
        require(tokenIds.length <= MAX_BATCH_LIMIT, "Batch too large");
        address user = tx.accounts.payer.key;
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
        if (stakedBy[tokenId] != address(0)) {
            return false;
        }
        _addStake(user, tokenId);
        return true;
    }

    function forceBatchRegisterStake(uint256[] calldata tokenIds, address user)
        external
        onlyOwner
        whenPaused
    {
        require(user != address(0), "Invalid user");
        require(tokenIds.length <= MAX_BATCH_LIMIT, "Batch too large");
        uint256 registeredCount = 0;

        for (uint256 i = 0; i < tokenIds.length; i++) {
            uint256 tokenId = tokenIds[i];
            if (stakedBy[tokenId] == address(0)) {
                _addStake(user, tokenId);
                emit ForceRegistered(user, tokenId);
                registeredCount++;
            }
        }

        emit ForceRegisteredBatch(user, registeredCount);
    }

    function batchUnstake(uint256[] calldata tokenIds) external {
        require(tokenIds.length <= MAX_BATCH_LIMIT, "Batch too large");
        address user = tx.accounts.payer.key;
        uint256 unstakedCount = 0;

        for (uint256 i = 0; i < tokenIds.length; i++) {
            uint256 tokenId = tokenIds[i];
            if (stakedBy[tokenId] == user) {
                delete stakedBy[tokenId];
                _removeStake(user, tokenId);
                emit Unstaked(user, tokenId);
                unstakedCount++;
            }
        }

        emit UnstakedBatch(user, unstakedCount);
    }

    function _addStake(address user, uint256 tokenId) internal {
        require(stakedBy[tokenId] == address(0), "Token already staked");

        stakedBy[tokenId] = user;
        _userStakedTokens[user].push(tokenId);
        _tokenIndex[user][tokenId] = _userStakedTokens[user].length - 1;
        lastStakedAt[tokenId] = uint64(block.timestamp);

        emit Staked(user, tokenId);
    }

    function _removeStake(address user, uint256 tokenId) internal {
        uint256[] storage userTokens = _userStakedTokens[user];
        uint256 index = _tokenIndex[user][tokenId];

        require(userTokens[index] == tokenId, "Index corruption");

        if (index != userTokens.length - 1) {
            uint256 lastTokenId = userTokens[userTokens.length - 1];
            userTokens[index] = lastTokenId;
            _tokenIndex[user][lastTokenId] = index;
        }

        userTokens.pop();
        delete _tokenIndex[user][tokenId];

        lastUnstakedAt[tokenId] = uint64(block.timestamp);
    }

    function adminRecover(uint256 tokenId, address to) external onlyOwner {
        require(to != address(0), "Invalid address");

        if (stakedBy[tokenId] != address(0)) {
            _removeStake(stakedBy[tokenId], tokenId);
            delete stakedBy[tokenId];
        }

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
        returns (uint64 stakedAt, uint64 unstakedAt)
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

    function _getElapsed(uint64 fromTimestamp) internal view returns (TimeElapsed memory) {
        if (fromTimestamp == 0 || fromTimestamp > block.timestamp) {
            return TimeElapsed(0, 0, 0, 0);
        }

        uint64 elapsed = uint64(block.timestamp) - fromTimestamp;
        uint64 daysElapsed = elapsed / 86400;
        elapsed %= 86400;
        uint64 hoursElapsed = elapsed / 3600;
        elapsed %= 3600;
        uint64 minutesElapsed = elapsed / 60;
        uint64 secondsElapsed = elapsed % 60;

        return TimeElapsed(daysElapsed, hoursElapsed, minutesElapsed, secondsElapsed);
    }

    function transferOwnership(address newOwner) external onlyOwner {
        pendingOwner = newOwner;
    }

    function acceptOwnership() external {
        require(tx.accounts.payer.key == pendingOwner, "Not pending owner");
        owner = pendingOwner;
        pendingOwner = address(0);
    }
}