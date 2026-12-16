// SPDX-License-Identifier: MIT
pragma solidity 0.8.28;

interface IERC721 {
    function balanceOf(address owner) external view returns (uint256);
    function transferFrom(address from, address to, uint256 tokenId) external;
}

contract Ownable {
    address private _owner;
    event OwnershipTransferred(address indexed previousOwner, address indexed newOwner);

    constructor(address initialOwner) {
        require(initialOwner != address(0));
        _owner = initialOwner;
        emit OwnershipTransferred(address(0), initialOwner);
    }

    modifier onlyOwner() {
        require(tx.accounts[0].is_signer);
        require(tx.accounts[0].key == _owner);
        _;
    }

    function owner() public view returns (address) {
        return _owner;
    }
}

contract Pausable {
    bool private _paused;
    event Paused(address account);
    event Unpaused(address account);

    constructor() {
        _paused = false;
    }

    modifier whenNotPaused() {
        require(!_paused);
        _;
    }

    function paused() public view returns (bool) {
        return _paused;
    }

    function _pause() internal {
        require(!_paused);
        _paused = true;
        emit Paused(tx.accounts[0].key);
    }

    function _unpause() internal {
        require(_paused);
        _paused = false;
        emit Unpaused(tx.accounts[0].key);
    }
}

contract ReentrancyGuard {
    uint256 private _status;

    constructor() {
        _status = 1;
    }

    modifier nonReentrant() {
        require(_status != 2);
        _status = 2;
        _;
        _status = 1;
    }
}

contract EvntBurner is Ownable, Pausable, ReentrancyGuard {
    string public constant NAME = "EvntBurner";
    string public constant VERSION = "5.0.0";

    address public constant DEAD_ADDRESS = address(0xdEaD);

    uint256 public constant HALVING_INTERVAL = 100_000;
    uint256 public constant INITIAL_REWARD_BASE = 50 ether;
    uint256 public constant BLUECHIP_BPS = 5000;
    uint256 public constant BPS_DENOMINATOR = 10_000;

    uint256 public constant MAX_BATCH = 50;
    uint256 public constant MAX_BLUECHIP_COLLECTIONS = 50;
    uint256 public constant MAX_WHITELIST_OPS_BATCH = 100;

    bytes4 public constant ERC721_INTERFACE_ID = 0x80ac58cd;

    enum Status {
        None,
        Burn,
        Bluechip
    }

    uint256 public totalBurns;
    mapping(address => Status) public collectionStatus;
    address[] public bluechipCollections;

    mapping(bytes32 => bool) private _seenInTx;

    event NFTBurned(address indexed user, address indexed collection, uint256 indexed tokenId);
    event Accrued(
        address indexed user,
        uint256 burnedCount,
        uint256 bluechipCount,
        uint256 totalEvnt,
        uint256 eraAtStart,
        uint256 eraAtEnd,
        uint256 totalBurnsAfter
    );
    event CollectionStatusSet(address indexed collection, Status indexed prevStatus, Status indexed newStatus);
    event ContractPaused(address indexed by);
    event ContractUnpaused(address indexed by);
    event TokensRescued(address indexed token, address indexed to, uint256 amount);

    constructor(address initialOwner) Ownable(initialOwner) {
        require(initialOwner != address(0));
    }

    function burnBatch(address[] calldata collections, uint256[] calldata tokenIds)
        external
        whenNotPaused
        nonReentrant
    {
        uint256 len = collections.length;
        require(len > 0);
        require(len == tokenIds.length);
        require(len <= MAX_BATCH);

        address caller = tx.accounts[0].key;
        bool userIsBluechip = _userHoldsAnyBluechip(caller);

        uint256 burnsBefore = totalBurns;
        uint256 totalEvnt;

        address lastCol;
        Status lastStatus;

        for (uint256 i = 0; i < len; i++) {
            address col = collections[i];
            uint256 tokenId = tokenIds[i];

            Status s;
            if (col == lastCol && i > 0) {
                s = lastStatus;
            } else {
                s = collectionStatus[col];
                lastCol = col;
                lastStatus = s;
            }

            require(s != Status.None);
            require(s == Status.Burn);

            bytes32 key = keccak256(abi.encodePacked(col, tokenId));
            require(!_seenInTx[key]);
            _seenInTx[key] = true;

            IERC721(col).transferFrom(caller, DEAD_ADDRESS, tokenId);

            emit NFTBurned(caller, col, tokenId);

            uint256 era = (burnsBefore + i) / HALVING_INTERVAL;
            uint256 baseReward = INITIAL_REWARD_BASE >> era;
            uint256 reward =
                userIsBluechip ? (baseReward * (BPS_DENOMINATOR + BLUECHIP_BPS)) / BPS_DENOMINATOR : baseReward;

            totalEvnt += reward;
        }

        uint256 burnsAfter = burnsBefore + len;
        totalBurns = burnsAfter;

        for (uint256 i = 0; i < len; i++) {
            bytes32 key = keccak256(abi.encodePacked(collections[i], tokenIds[i]));
            _seenInTx[key] = false;
        }

        emit Accrued(
            caller,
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
        returns (uint256 totalEvnt, uint256[] memory perNftReward)
    {
        uint256 len = collections.length;
        require(len > 0);
        require(len <= MAX_BATCH);

        perNftReward = new uint256[](len);
        uint256 burnsBefore = totalBurns;

        for (uint256 i = 0; i < len; i++) {
            address col = collections[i];
            Status s = collectionStatus[col];
            if (s == Status.Burn) {
                uint256 era = (burnsBefore + i) / HALVING_INTERVAL;
                uint256 baseReward = INITIAL_REWARD_BASE >> era;
                perNftReward[i] = baseReward;
                totalEvnt += baseReward;
            }
        }
    }

    function currentRewardBase() external view returns (uint256) {
        return INITIAL_REWARD_BASE >> (totalBurns / HALVING_INTERVAL);
    }

    function currentEra() external view returns (uint256) {
        return totalBurns / HALVING_INTERVAL;
    }

    function burnsUntilNextHalving() external view returns (uint256) {
        return HALVING_INTERVAL - (totalBurns % HALVING_INTERVAL);
    }

    function isBurnCollection(address col) external view returns (bool) {
        return collectionStatus[col] == Status.Burn;
    }

    function isBluechipCollection(address col) external view returns (bool) {
        return collectionStatus[col] == Status.Bluechip;
    }

    function bluechipCount() external view returns (uint256) {
        return bluechipCollections.length;
    }

    function getBluechipCollections() external view returns (address[] memory) {
        return bluechipCollections;
    }

    function _userHoldsAnyBluechip(address user) internal view returns (bool) {
        uint256 len = bluechipCollections.length;
        for (uint256 i = 0; i < len; i++) {
            address bc = bluechipCollections[i];
            uint256 bal = IERC721(bc).balanceOf(user);
            if (bal > 0) {
                return true;
            }
        }
        return false;
    }

    function addCollections(address[] calldata cols, Status target) external onlyOwner {
        uint256 len = cols.length;
        require(len > 0);
        require(len <= MAX_WHITELIST_OPS_BATCH);
        require(target != Status.None);

        for (uint256 i = 0; i < len; i++) {
            address col = cols[i];
            require(col != address(0));
            require(col != DEAD_ADDRESS && col != address(this));

            Status prev = collectionStatus[col];
            require(prev != target);

            if (target == Status.Bluechip) {
                require(bluechipCollections.length < MAX_BLUECHIP_COLLECTIONS);
                bluechipCollections.push(col);
            }
            if (prev == Status.Bluechip) {
                _removeBluechipFromArray(col);
            }

            collectionStatus[col] = target;
            emit CollectionStatusSet(col, prev, target);
        }
    }

    function removeCollections(address[] calldata cols) external onlyOwner {
        uint256 len = cols.length;
        require(len > 0);
        require(len <= MAX_WHITELIST_OPS_BATCH);

        for (uint256 i = 0; i < len; i++) {
            address col = cols[i];
            Status prev = collectionStatus[col];
            require(prev != Status.None);

            if (prev == Status.Bluechip) {
                _removeBluechipFromArray(col);
            }

            collectionStatus[col] = Status.None;
            emit CollectionStatusSet(col, prev, Status.None);
        }
    }

    function _removeBluechipFromArray(address col) internal {
        uint256 len = bluechipCollections.length;
        for (uint256 i = 0; i < len; i++) {
            if (bluechipCollections[i] == col) {
                if (i != len - 1) {
                    bluechipCollections[i] = bluechipCollections[len - 1];
                }
                bluechipCollections.pop();
                return;
            }
        }
    }

    function pause() external onlyOwner {
        _pause();
        emit ContractPaused(tx.accounts[0].key);
    }

    function unpause() external onlyOwner {
        _unpause();
        emit ContractUnpaused(tx.accounts[0].key);
    }

    function rescueTokens(address token, address to, uint256 amount) external onlyOwner {
        require(token != address(0));
        require(to != address(0));
        (bool ok, bytes memory data) = token.call(abi.encodeWithSignature("transfer(address,uint256)", to, amount));
        require(ok && (data.length == 0 || abi.decode(data, (bool))));
        emit TokensRescued(token, to, amount);
    }
}