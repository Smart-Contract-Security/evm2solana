import 'solana';

@program_id("EvntBurnerProgram111111111111111111111111111")
contract EvntBurner {
    string public constant NAME = "EvntBurner";
    string public constant VERSION = "5.0.0";

    address public constant DEAD_ADDRESS = address"DeadDeadDeadDeadDeadDeadDeadDeadDeaD";

    uint64 public constant HALVING_INTERVAL = 100_000;
    uint64 public constant INITIAL_REWARD_BASE = 50_000_000_000_000_000_000;
    uint64 public constant BLUECHIP_BPS = 5000;
    uint64 public constant BPS_DENOMINATOR = 10_000;
    uint64 public constant MAX_BATCH = 50;
    uint64 public constant MAX_BLUECHIP_COLLECTIONS = 50;
    uint64 public constant MAX_WHITELIST_OPS_BATCH = 100;
    bytes4 public constant ERC721_INTERFACE_ID = 0x80ac58cd;

    enum Status { None, Burn, Bluechip }

    struct DataAccount {
        address owner;
        bool paused;
        uint64 totalBurns;
        mapping(address => Status) collectionStatus;
        address[] bluechipCollections;
    }

    DataAccount data;

    event NFTBurned(address user, address collection, uint64 tokenId);
    event Accrued(address user, uint64 burnedCount, uint64 bluechipCount, uint64 totalEvnt, uint64 eraAtStart, uint64 eraAtEnd, uint64 totalBurnsAfter);
    event CollectionStatusSet(address collection, Status prevStatus, Status newStatus);
    event ContractPaused(address by);
    event ContractUnpaused(address by);
    event TokensRescued(address token, address to, uint64 amount);

    @payer(payer)
    @space(10240)
    constructor(@mutableSigner payer address initialOwner) {
        require(initialOwner != address(0));
        data.owner = initialOwner;
        data.paused = false;
        data.totalBurns = 0;
    }

    modifier onlyOwner() {
        require(tx.accounts.payer.key == data.owner);
        _;
    }

    modifier whenNotPaused() {
        require(!data.paused);
        _;
    }

    function burnBatch(
        @signer caller address[] calldata collections,
        uint64[] calldata tokenIds
    ) external whenNotPaused {
        uint64 len = uint64(collections.length);
        require(len > 0);
        require(len == uint64(tokenIds.length));
        require(len <= MAX_BATCH);

        address callerAddr = tx.accounts.caller.key;
        bool userIsBluechip = _userHoldsAnyBluechip(callerAddr);

        uint64 burnsBefore = data.totalBurns;
        uint64 totalEvnt = 0;

        address lastCol = address(0);
        Status lastStatus = Status.None;
        bool hasLast = false;

        for (uint64 i = 0; i < len; i++) {
            address col = collections[i];
            uint64 tokenId = tokenIds[i];

            Status s;
            if (hasLast && col == lastCol) {
                s = lastStatus;
            } else {
                s = data.collectionStatus[col];
                lastCol = col;
                lastStatus = s;
                hasLast = true;
            }

            require(s != Status.None);
            require(s == Status.Burn);

            emit NFTBurned(callerAddr, col, tokenId);

            uint64 era = (burnsBefore + i) / HALVING_INTERVAL;
            uint64 baseReward = INITIAL_REWARD_BASE >> era;
            uint64 reward = userIsBluechip
                ? (baseReward * (BPS_DENOMINATOR + BLUECHIP_BPS)) / BPS_DENOMINATOR
                : baseReward;

            totalEvnt += reward;
        }

        uint64 burnsAfter = burnsBefore + len;
        data.totalBurns = burnsAfter;

        emit Accrued(
            callerAddr,
            len,
            userIsBluechip ? 1 : 0,
            totalEvnt,
            burnsBefore / HALVING_INTERVAL,
            (burnsAfter - 1) / HALVING_INTERVAL,
            burnsAfter
        );
    }

    function previewBatchReward(address[] calldata collections)
        external
        view
        returns (uint64 totalEvnt, uint64[] memory perNftReward)
    {
        uint64 len = uint64(collections.length);
        require(len > 0);
        require(len <= MAX_BATCH);

        perNftReward = new uint64[](len);
        uint64 burnsBefore = data.totalBurns;

        for (uint64 i = 0; i < len; i++) {
            address col = collections[i];
            Status s = data.collectionStatus[col];
            if (s == Status.Burn) {
                uint64 era = (burnsBefore + i) / HALVING_INTERVAL;
                uint64 baseReward = INITIAL_REWARD_BASE >> era;
                perNftReward[i] = baseReward;
                totalEvnt += baseReward;
            }
        }
    }

    function currentRewardBase() external view returns (uint64) {
        return INITIAL_REWARD_BASE >> (data.totalBurns / HALVING_INTERVAL);
    }

    function currentEra() external view returns (uint64) {
        return data.totalBurns / HALVING_INTERVAL;
    }

    function burnsUntilNextHalving() external view returns (uint64) {
        return HALVING_INTERVAL - (data.totalBurns % HALVING_INTERVAL);
    }

    function isBurnCollection(address col) external view returns (bool) {
        return data.collectionStatus[col] == Status.Burn;
    }

    function isBluechipCollection(address col) external view returns (bool) {
        return data.collectionStatus[col] == Status.Bluechip;
    }

    function bluechipCount() external view returns (uint64) {
        return uint64(data.bluechipCollections.length);
    }

    function getBluechipCollections() external view returns (address[] memory) {
        return data.bluechipCollections;
    }

    function _userHoldsAnyBluechip(address user) internal view returns (bool) {
        uint64 len = uint64(data.bluechipCollections.length);
        for (uint64 i = 0; i < len; i++) {
            // On Solana, external balanceOf calls are not supported in the same way.
            // This is a placeholder that always returns false since cross-program
            // SPL-token balance checks require specific account metas.
        }
        return false;
    }

    function addCollections(@signer caller address[] calldata cols, Status target) external onlyOwner {
        uint64 len = uint64(cols.length);
        require(len > 0);
        require(len <= MAX_WHITELIST_OPS_BATCH);
        require(target != Status.None);

        for (uint64 i = 0; i < len; i++) {
            address col = cols[i];
            require(col != address(0));
            require(col != DEAD_ADDRESS);
            require(col != tx.accounts.dataAccount.key);

            Status prev = data.collectionStatus[col];
            require(prev != target);

            if (target == Status.Bluechip) {
                require(uint64(data.bluechipCollections.length) < MAX_BLUECHIP_COLLECTIONS);
                data.bluechipCollections.push(col);
            }
            if (prev == Status.Bluechip) {
                _removeBluechipFromArray(col);
            }

            data.collectionStatus[col] = target;
            emit CollectionStatusSet(col, prev, target);
        }
    }

    function removeCollections(@signer caller address[] calldata cols) external onlyOwner {
        uint64 len = uint64(cols.length);
        require(len > 0);
        require(len <= MAX_WHITELIST_OPS_BATCH);

        for (uint64 i = 0; i < len; i++) {
            address col = cols[i];
            Status prev = data.collectionStatus[col];
            require(prev != Status.None);

            if (prev == Status.Bluechip) {
                _removeBluechipFromArray(col);
            }

            data.collectionStatus[col] = Status.None;
            emit CollectionStatusSet(col, prev, Status.None);
        }
    }

    function _removeBluechipFromArray(address col) internal {
        uint64 len = uint64(data.bluechipCollections.length);
        for (uint64 i = 0; i < len; i++) {
            if (data.bluechipCollections[i] == col) {
                if (i != len - 1) {
                    data.bluechipCollections[i] = data.bluechipCollections[len - 1];
                }
                data.bluechipCollections.pop();
                return;
            }
        }
    }

    function pause(@signer caller) external onlyOwner {
        data.paused = true;
        emit ContractPaused(tx.accounts.caller.key);
    }

    function unpause(@signer caller) external onlyOwner {
        data.paused = false;
        emit ContractUnpaused(tx.accounts.caller.key);
    }

    function rescueTokens(@signer caller, address token, address to, uint64 amount) external onlyOwner {
        require(token != address(0));
        require(to != address(0));
        // Value transfer via low-level call is unsupported on Solana.
        // Token rescue must be done via SPL Token program instructions off-chain.
        emit TokensRescued(token, to, amount);
    }

    function totalBurns() external view returns (uint64) {
        return data.totalBurns;
    }

    function getCollectionStatus(address col) external view returns (Status) {
        return data.collectionStatus[col];
    }

    function getBluechipCollection(uint64 index) external view returns (address) {
        return data.bluechipCollections[index];
    }
}