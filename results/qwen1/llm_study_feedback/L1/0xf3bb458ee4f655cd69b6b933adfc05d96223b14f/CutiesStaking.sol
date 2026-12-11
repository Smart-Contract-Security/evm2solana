// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

interface IERC721 {
    function ownerOf(uint256 tokenId) external view returns (address);
    function safeTransferFrom(address from, address to, uint256 tokenId) external;
}

@program_id("CutiesStaking111111111111111111111111")
contract CutiesStaking {
    address public owner;
    modifier onlyOwner(address signer) {
        require(signer == owner);
        _;
    }

    event OwnershipTransferred(address indexed previousOwner, address indexed newOwner);

    function transferOwnership(address newOwner, address signer) external onlyOwner(signer) {
        require(newOwner != address(0));
        emit OwnershipTransferred(owner, newOwner);
        owner = newOwner;
    }

    bool public paused;
    event PausedSet(bool paused);
    modifier whenNotPaused() {
        require(!paused);
        _;
    }
    function setPaused(bool v, address signer) external onlyOwner(signer) { paused = v; emit PausedSet(v); }

    struct CollectionConfig {
        bool   enabled;
        uint64 pointsPerHour;
        uint64 meowPerHour;
        uint64 xpPerHour;
        uint16 raffleMultiplier;
    }
    mapping(address => CollectionConfig) public collections;
    address[] public collectionList;
    mapping(address => bool) private _knownCollection;

    event CollectionConfigured(
        address indexed collection,
        bool    enabled,
        uint64  pointsPerHour,
        uint64  meowPerHour,
        uint64  xpPerHour,
        uint16  raffleMultiplier
    );

    function configureCollection(
        address collection,
        bool    enabled,
        uint64  pointsPerHour,
        uint64  meowPerHour,
        uint64  xpPerHour,
        uint16  raffleMultiplier,
        address signer
    ) external onlyOwner(signer) {
        require(collection != address(0));
        collections[collection] = CollectionConfig({
            enabled:           enabled,
            pointsPerHour:     pointsPerHour,
            meowPerHour:       meowPerHour,
            xpPerHour:         xpPerHour,
            raffleMultiplier:  raffleMultiplier
        });
        if (!_knownCollection[collection]) {
            _knownCollection[collection] = true;
            collectionList.push(collection);
        }
        emit CollectionConfigured(collection, enabled, pointsPerHour, meowPerHour, xpPerHour, raffleMultiplier);
    }

    function getCollections() external view returns (address[] memory) {
        return collectionList;
    }

    struct Stake {
        address owner;
        uint64  stakedAt;
    }
    mapping(address => mapping(uint256 => Stake)) public stakes;
    mapping(address => mapping(address => uint256[])) private _userTokens;
    mapping(address => mapping(address => mapping(uint256 => uint256))) private _userTokenIndex;

    uint256 public constant LOCK_PERIOD = 24 hours;

    event Staked(address indexed user, address indexed collection, uint256 indexed tokenId, uint64 timestamp);
    event Unstaked(address indexed user, address indexed collection, uint256 indexed tokenId, uint64 timestamp);

    @payer(payer)
    constructor(address payer) {
        owner = payer;
        emit OwnershipTransferred(address(0), payer);
    }

    function stake(address collection, uint256[] calldata tokenIds, address signer) external whenNotPaused {
        CollectionConfig memory cfg = collections[collection];
        require(cfg.enabled);
        require(tokenIds.length > 0);
        uint64 nowTs = uint64(block.timestamp);
        for (uint256 i = 0; i < tokenIds.length; i++) {
            uint256 tokenId = tokenIds[i];
            IERC721(collection).safeTransferFrom(signer, address(this), tokenId);
            stakes[collection][tokenId] = Stake({owner: signer, stakedAt: nowTs});
            uint256[] storage list = _userTokens[signer][collection];
            list.push(tokenId);
            _userTokenIndex[signer][collection][tokenId] = list.length;
            emit Staked(signer, collection, tokenId, nowTs);
        }
    }

    function unstake(address collection, uint256[] calldata tokenIds, address signer) external {
        require(tokenIds.length > 0);
        for (uint256 i = 0; i < tokenIds.length; i++) {
            uint256 tokenId = tokenIds[i];
            Stake memory s = stakes[collection][tokenId];
            require(s.owner == signer);
            require(uint256(s.stakedAt) + LOCK_PERIOD <= block.timestamp);
            delete stakes[collection][tokenId];
            _removeFromUserList(signer, collection, tokenId);
            IERC721(collection).safeTransferFrom(address(this), signer, tokenId);
            emit Unstaked(signer, collection, tokenId, uint64(block.timestamp));
        }
    }

    function rescueERC721(address collection, uint256 tokenId, address to, address signer) external onlyOwner(signer) {
        require(stakes[collection][tokenId].owner == address(0));
        IERC721(collection).safeTransferFrom(address(this), to, tokenId);
    }

    function _removeFromUserList(address user, address collection, uint256 tokenId) internal {
        uint256 idx1 = _userTokenIndex[user][collection][tokenId];
        require(idx1 != 0);
        uint256 idx = idx1 - 1;
        uint256[] storage list = _userTokens[user][collection];
        uint256 lastIdx = list.length - 1;
        if (idx != lastIdx) {
            uint256 last = list[lastIdx];
            list[idx] = last;
            _userTokenIndex[user][collection][last] = idx + 1;
        }
        list.pop();
        delete _userTokenIndex[user][collection][tokenId];
    }

    function getStakedTokens(address user, address collection) external view returns (uint256[] memory) {
        return _userTokens[user][collection];
    }

    function getStakedDetails(address user, address collection)
        external
        view
        returns (uint256[] memory tokenIds, uint64[] memory stakedAt, uint64[] memory unlockAt)
    {
        uint256[] storage list = _userTokens[user][collection];
        uint256 n = list.length;
        tokenIds = new uint256[](n);
        stakedAt = new uint64[](n);
        unlockAt = new uint64[](n);
        for (uint256 i = 0; i < n; i++) {
            uint256 tid = list[i];
            Stake memory s = stakes[collection][tid];
            tokenIds[i] = tid;
            stakedAt[i] = s.stakedAt;
            unlockAt[i] = s.stakedAt + uint64(LOCK_PERIOD);
        }
    }

    function pendingRewards(address user, address collection)
        external
        view
        returns (uint256 points, uint256 meow, uint256 xp)
    {
        CollectionConfig memory cfg = collections[collection];
        uint256[] storage list = _userTokens[user][collection];
        uint256 nowTs = block.timestamp;
        for (uint256 i = 0; i < list.length; i++) {
            uint256 elapsed = nowTs - stakes[collection][list[i]].stakedAt;
            uint256 h = elapsed / 3600;
            points += h * cfg.pointsPerHour;
            meow   += h * cfg.meowPerHour;
            xp     += h * cfg.xpPerHour;
        }
    }

    function stakedCount(address user, address collection) external view returns (uint256) {
        return _userTokens[user][collection].length;
    }

    function onERC721Received(address, address, uint256, bytes calldata)
        external
        pure
        returns (bytes4)
    {
        return 0x150b7a02;
    }
}