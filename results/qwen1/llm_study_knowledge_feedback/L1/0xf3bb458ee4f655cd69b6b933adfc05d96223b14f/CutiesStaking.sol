import 'solana';

@program_id("CutiesStaking111111111111111111111111111")
contract CutiesStaking {
    address public owner;
    bool public paused;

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

    struct Stake {
        address staker;
        uint64  stakedAt;
    }

    mapping(address => mapping(uint64 => Stake)) public stakes;
    mapping(address => mapping(address => uint64[])) private _userTokens;
    mapping(address => mapping(address => mapping(uint64 => uint64))) private _userTokenIndex;

    uint64 public constant LOCK_PERIOD = 86400;

    event OwnershipTransferred(address previousOwner, address newOwner);
    event PausedSet(bool paused);
    event CollectionConfigured(
        address collection,
        bool    enabled,
        uint64  pointsPerHour,
        uint64  meowPerHour,
        uint64  xpPerHour,
        uint16  raffleMultiplier
    );
    event Staked(address user, address collection, uint64 tokenId, uint64 timestamp);
    event Unstaked(address user, address collection, uint64 tokenId, uint64 timestamp);

    modifier onlyOwner() {
        require(tx.accounts.owner.key == owner);
        _;
    }

    modifier whenNotPaused() {
        require(!paused);
        _;
    }

    @payer(payerAccount)
    @space(512)
    constructor(@mutableSigner payerAccount) {
        owner = tx.accounts.payerAccount.key;
        emit OwnershipTransferred(address(0), tx.accounts.payerAccount.key);
    }

    function transferOwnership(address newOwner) external onlyOwner {
        require(newOwner != address(0));
        emit OwnershipTransferred(owner, newOwner);
        owner = newOwner;
    }

    function setPaused(bool v) external onlyOwner {
        paused = v;
        emit PausedSet(v);
    }

    function configureCollection(
        address collection,
        bool    enabled,
        uint64  pointsPerHour,
        uint64  meowPerHour,
        uint64  xpPerHour,
        uint16  raffleMultiplier
    ) external onlyOwner {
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

    @account(caller)
    function stake(address collection, uint64[] calldata tokenIds) external whenNotPaused {
        CollectionConfig memory cfg = collections[collection];
        require(cfg.enabled);
        require(tokenIds.length > 0);
        uint64 nowTs = uint64(block.timestamp);
        address callerAddr = tx.accounts.caller.key;
        for (uint64 i = 0; i < tokenIds.length; i++) {
            uint64 tokenId = tokenIds[i];
            stakes[collection][tokenId] = Stake({staker: callerAddr, stakedAt: nowTs});
            uint64[] storage list = _userTokens[callerAddr][collection];
            list.push(tokenId);
            _userTokenIndex[callerAddr][collection][tokenId] = uint64(list.length);
            emit Staked(callerAddr, collection, tokenId, nowTs);
        }
    }

    @account(caller)
    function unstake(address collection, uint64[] calldata tokenIds) external {
        require(tokenIds.length > 0);
        address callerAddr = tx.accounts.caller.key;
        for (uint64 i = 0; i < tokenIds.length; i++) {
            uint64 tokenId = tokenIds[i];
            Stake memory s = stakes[collection][tokenId];
            require(s.staker == callerAddr);
            require(uint64(s.stakedAt) + LOCK_PERIOD <= block.timestamp);
            delete stakes[collection][tokenId];
            _removeFromUserList(callerAddr, collection, tokenId);
            emit Unstaked(callerAddr, collection, tokenId, uint64(block.timestamp));
        }
    }

    function rescueERC721(address collection, uint64 tokenId, address to) external onlyOwner {
        require(stakes[collection][tokenId].staker == address(0));
    }

    function _removeFromUserList(address user, address collection, uint64 tokenId) internal {
        uint64 idx1 = _userTokenIndex[user][collection][tokenId];
        require(idx1 != 0);
        uint64 idx = idx1 - 1;
        uint64[] storage list = _userTokens[user][collection];
        uint64 lastIdx = uint64(list.length) - 1;
        if (idx != lastIdx) {
            uint64 last = list[lastIdx];
            list[idx] = last;
            _userTokenIndex[user][collection][last] = idx + 1;
        }
        list.pop();
        delete _userTokenIndex[user][collection][tokenId];
    }

    function getStakedTokens(address user, address collection) external view returns (uint64[] memory) {
        return _userTokens[user][collection];
    }

    function getStakedDetails(address user, address collection)
        external
        view
        returns (uint64[] memory tokenIds, uint64[] memory stakedAt, uint64[] memory unlockAt)
    {
        uint64[] storage list = _userTokens[user][collection];
        uint64 n = uint64(list.length);
        tokenIds = new uint64[](n);
        stakedAt = new uint64[](n);
        unlockAt = new uint64[](n);
        for (uint64 i = 0; i < n; i++) {
            uint64 tid = list[i];
            Stake memory s = stakes[collection][tid];
            tokenIds[i] = tid;
            stakedAt[i] = s.stakedAt;
            unlockAt[i] = s.stakedAt + LOCK_PERIOD;
        }
    }

    function pendingRewards(address user, address collection)
        external
        view
        returns (uint64 points, uint64 meow, uint64 xp)
    {
        CollectionConfig memory cfg = collections[collection];
        uint64[] storage list = _userTokens[user][collection];
        uint64 nowTs = uint64(block.timestamp);
        for (uint64 i = 0; i < list.length; i++) {
            uint64 elapsed = nowTs - stakes[collection][list[i]].stakedAt;
            uint64 h = elapsed / 3600;
            points += h * cfg.pointsPerHour;
            meow   += h * cfg.meowPerHour;
            xp     += h * cfg.xpPerHour;
        }
    }

    function stakedCount(address user, address collection) external view returns (uint64) {
        return uint64(_userTokens[user][collection].length);
    }
}