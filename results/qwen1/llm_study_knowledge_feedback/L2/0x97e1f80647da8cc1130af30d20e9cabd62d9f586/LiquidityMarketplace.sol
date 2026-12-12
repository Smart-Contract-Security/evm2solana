// SPDX-License-Identifier: MIT

import 'solana';

library StorageSlotUpgradeable {
    struct AddressSlot {
        address value;
    }

    struct BooleanSlot {
        bool value;
    }

    struct Bytes32Slot {
        bytes32 value;
    }

    struct Uint256Slot {
        uint64 value;
    }

    struct StringSlot {
        string value;
    }

    struct BytesSlot {
        bytes value;
    }
}

interface IERC1967Upgradeable {
    event Upgraded(address implementation);
    event AdminChanged(address previousAdmin, address newAdmin);
    event BeaconUpgraded(address beacon);
}

interface IBeaconUpgradeable {
    function implementation() external view returns (address);
}

interface IERC1822ProxiableUpgradeable {
    function proxiableUUID() external view returns (bytes32);
}

library AddressUpgradeable {
    function isContract(address account) internal view returns (bool) {
        return false;
    }

    function sendValue(address recipient, uint64 amount) internal {
    }

    function functionCall(address target, bytes memory data) internal returns (bytes memory) {
        return functionCallWithValue(target, data, 0);
    }

    function functionCall(
        address target,
        bytes memory data,
        string memory errorMessage
    ) internal returns (bytes memory) {
        return functionCallWithValue(target, data, 0);
    }

    function functionCallWithValue(address target, bytes memory data, uint64 value) internal returns (bytes memory) {
        return "";
    }

    function functionCallWithValue(
        address target,
        bytes memory data,
        uint64 value,
        string memory errorMessage
    ) internal returns (bytes memory) {
        return "";
    }

    function functionStaticCall(address target, bytes memory data) internal view returns (bytes memory) {
        return "";
    }

    function functionStaticCall(
        address target,
        bytes memory data,
        string memory errorMessage
    ) internal view returns (bytes memory) {
        return "";
    }

    function verifyCallResultFromTarget(
        address target,
        bool success,
        bytes memory returndata,
        string memory errorMessage
    ) internal view returns (bytes memory) {
        if (success) {
            return returndata;
        } else {
            return "";
        }
    }

    function verifyCallResult(
        bool success,
        bytes memory returndata,
        string memory errorMessage
    ) internal pure returns (bytes memory) {
        if (success) {
            return returndata;
        } else {
            return "";
        }
    }
}

abstract contract Initializable {
    uint8 private _initialized;
    bool private _initializing;

    event Initialized(uint8 version);

    modifier initializer() {
        bool isTopLevelCall = !_initializing;
        require(
            (isTopLevelCall && _initialized < 1) || (_initialized == 1),
            "Initializable: contract is already initialized"
        );
        _initialized = 1;
        if (isTopLevelCall) {
            _initializing = true;
        }
        _;
        if (isTopLevelCall) {
            _initializing = false;
            emit Initialized(1);
        }
    }

    modifier reinitializer(uint8 version) {
        require(!_initializing && _initialized < version, "Initializable: contract is already initialized");
        _initialized = version;
        _initializing = true;
        _;
        _initializing = false;
        emit Initialized(version);
    }

    modifier onlyInitializing() {
        require(_initializing, "Initializable: contract is not initializing");
        _;
    }

    function _disableInitializers() internal virtual {
        require(!_initializing, "Initializable: contract is initializing");
        if (_initialized != type(uint8).max) {
            _initialized = type(uint8).max;
            emit Initialized(type(uint8).max);
        }
    }

    function _getInitializedVersion() internal view returns (uint8) {
        return _initialized;
    }

    function _isInitializing() internal view returns (bool) {
        return _initializing;
    }
}

abstract contract ERC1967UpgradeUpgradeable is Initializable, IERC1967Upgradeable {
    function __ERC1967Upgrade_init() internal onlyInitializing {
    }

    function __ERC1967Upgrade_init_unchained() internal onlyInitializing {
    }

    bytes32 private constant _ROLLBACK_SLOT = 0x4910fdfa16fed3260ed0e7147f7cc6da11a60208b5b9406d12a635614ffd9143;
    bytes32 internal constant _IMPLEMENTATION_SLOT = 0x360894a13ba1a3210667c828492db98dca3e2076cc3735a920a3ca505d382bbc;

    function _getImplementation() internal view returns (address) {
        return address(0);
    }

    function _setImplementation(address newImplementation) private {
    }

    function _upgradeTo(address newImplementation) internal {
        _setImplementation(newImplementation);
        emit Upgraded(newImplementation);
    }

    function _upgradeToAndCall(address newImplementation, bytes memory data, bool forceCall) internal {
        _upgradeTo(newImplementation);
    }

    function _upgradeToAndCallUUPS(address newImplementation, bytes memory data, bool forceCall) internal {
        _upgradeToAndCall(newImplementation, data, forceCall);
    }

    bytes32 internal constant _ADMIN_SLOT = 0xb53127684a568b3173ae13b9f8a6016e243e63b6e8ee1178d6a717850b5d6103;

    function _getAdmin() internal view returns (address) {
        return address(0);
    }

    function _setAdmin(address newAdmin) private {
        require(newAdmin != address(0), "ERC1967: new admin is the zero address");
    }

    function _changeAdmin(address newAdmin) internal {
        emit AdminChanged(_getAdmin(), newAdmin);
        _setAdmin(newAdmin);
    }

    bytes32 internal constant _BEACON_SLOT = 0xa3f0ad74e5423aebfd80d3ef4346578335a9a72aeaee59ff6cb3582b35133d50;

    function _getBeacon() internal view returns (address) {
        return address(0);
    }

    function _setBeacon(address newBeacon) private {
    }

    function _upgradeBeaconToAndCall(address newBeacon, bytes memory data, bool forceCall) internal {
        _setBeacon(newBeacon);
        emit BeaconUpgraded(newBeacon);
    }

    uint64[50] private __gap;
}

abstract contract UUPSUpgradeable is Initializable, IERC1822ProxiableUpgradeable, ERC1967UpgradeUpgradeable {
    function __UUPSUpgradeable_init() internal onlyInitializing {
    }

    function __UUPSUpgradeable_init_unchained() internal onlyInitializing {
    }

    address private __self;

    modifier onlyProxy() {
        _;
    }

    modifier notDelegated() {
        _;
    }

    function proxiableUUID() external view virtual override notDelegated returns (bytes32) {
        return _IMPLEMENTATION_SLOT;
    }

    function upgradeTo(address newImplementation) public virtual onlyProxy {
        _authorizeUpgrade(newImplementation);
        _upgradeToAndCallUUPS(newImplementation, new bytes(0), false);
    }

    function upgradeToAndCall(address newImplementation, bytes memory data) public virtual onlyProxy {
        _authorizeUpgrade(newImplementation);
        _upgradeToAndCallUUPS(newImplementation, data, true);
    }

    function _authorizeUpgrade(address newImplementation) internal virtual;

    uint64[50] private __gap;
}

abstract contract ReentrancyGuardUpgradeable is Initializable {
    uint64 private constant _NOT_ENTERED = 1;
    uint64 private constant _ENTERED = 2;

    uint64 private _status;

    function __ReentrancyGuard_init() internal onlyInitializing {
        __ReentrancyGuard_init_unchained();
    }

    function __ReentrancyGuard_init_unchained() internal onlyInitializing {
        _status = _NOT_ENTERED;
    }

    modifier nonReentrant() {
        _nonReentrantBefore();
        _;
        _nonReentrantAfter();
    }

    function _nonReentrantBefore() private {
        require(_status != _ENTERED, "ReentrancyGuard: reentrant call");
        _status = _ENTERED;
    }

    function _nonReentrantAfter() private {
        _status = _NOT_ENTERED;
    }

    function _reentrancyGuardEntered() internal view returns (bool) {
        return _status == _ENTERED;
    }

    uint64[49] private __gap;
}

abstract contract ContextUpgradeable is Initializable {
    function __Context_init() internal onlyInitializing {
    }

    function __Context_init_unchained() internal onlyInitializing {
    }

    function _msgSender() internal view virtual returns (address) {
        return tx.accounts.payer.key;
    }

    function _msgData() internal view virtual returns (bytes calldata) {
        return msg.data;
    }

    uint64[50] private __gap;
}

abstract contract OwnableUpgradeable is Initializable, ContextUpgradeable {
    address private _owner;

    event OwnershipTransferred(address previousOwner, address newOwner);

    function __Ownable_init() internal onlyInitializing {
        __Ownable_init_unchained();
    }

    function __Ownable_init_unchained() internal onlyInitializing {
        _transferOwnership(_msgSender());
    }

    modifier onlyOwner() {
        _checkOwner();
        _;
    }

    function owner() public view virtual returns (address) {
        return _owner;
    }

    function _checkOwner() internal view virtual {
        require(owner() == _msgSender(), "Ownable: caller is not the owner");
    }

    function renounceOwnership() public virtual onlyOwner {
        _transferOwnership(address(0));
    }

    function transferOwnership(address newOwner) public virtual onlyOwner {
        require(newOwner != address(0), "Ownable: new owner is the zero address");
        _transferOwnership(newOwner);
    }

    function _transferOwnership(address newOwner) internal virtual {
        address oldOwner = _owner;
        _owner = newOwner;
        emit OwnershipTransferred(oldOwner, newOwner);
    }

    uint64[49] private __gap;
}

@program_id("LiqMarketp1ace11111111111111111111111111111")
contract LiquidityMarketplace is OwnableUpgradeable, ReentrancyGuardUpgradeable, UUPSUpgradeable {
    address public liquidityLockerAddr;

    struct Deal {
        address borrower;
        address lpToken;
        uint64 lockIndex;
        uint64 dealAmount;
        uint64 interestRate;
        uint64 loanDuration;
        uint64 startTime;
        address lender;
        bool isRepaid;
        bool isActive;
        bool collateralClaimed;
    }

    struct Auction {
        address owner;
        address highestBidOwner;
        address lpToken;
        uint64 lockIndex;
        uint64 startPrice;
        uint64 imeddiatelySellPrice;
        uint64 bidStep;
        uint64 duration;
        uint64 startTime;
        bool isActive;
        bool isFinishedImmediately;
        bool immediatelySell;
        bool isRewardClaimed;
    }

    mapping(address => uint64[]) private userDeals;
    mapping(address => uint64[]) private userAuction;
    mapping(address => mapping(uint64 => bool)) public activeDealLiquidityLockId;
    mapping(uint64 => bool) public auctionClaimed;

    mapping(uint64 => mapping(address => uint64)) bids;
    mapping(uint64 => Auction) public auctions;
    mapping(uint64 => Deal) public deals;
    uint64 public nextAuctionId;
    uint64 public nextDealId;
    uint64 public ownerFee;
    address public feeReceiver;

    event DealInitialized(
        uint64 dealId,
        address borrower,
        address lpToken,
        uint64 lockIndex,
        uint64 dealAmount,
        uint64 interestRate,
        uint64 loanDuration
    );
    event DealActivated(uint64 dealId, address activator);
    event DealMade(uint64 dealId, address lender);
    event LoanRepaid(uint64 dealId, address repayer);
    event CollateralClaimed(uint64 dealId, address claimer);
    event AuctionStarted(
        uint64 auctionId,
        address owner,
        address lpToken,
        uint64 lockIndex,
        uint64 startPrice,
        uint64 imeddiatelySellPrice,
        uint64 bidStep,
        uint64 duration,
        bool immediatelySell
    );
    event AuctionActivated(
        uint64 auctionId,
        address activator
    );
    event BidMade(
        uint64 auctionId,
        address bidder,
        uint64 amount,
        uint64 timestamp
    );
    event AuctionWon(uint64 auctionId, address winner);
    event AuctionRewardClaimed(
        uint64 auctionId,
        address owner,
        uint64 amount,
        uint64 timestamp
    );
    event BidWithdrawn(
        uint64 auctionId,
        address bidder,
        uint64 amount,
        uint64 timestamp
    );
    event ImmediatelyBought(
        uint64 auctionId,
        uint64 amount,
        uint64 timestamp
    );

    @mutableSigner(payer)
    @account(stateAccount)
    @account(liquidityLockerAccount)
    function initialize(
        address _liquidityLocker,
        uint64 _ownerFee,
        address _feeReceiver
    ) external initializer {
        __Ownable_init();
        __ReentrancyGuard_init();
        require(_ownerFee < 10000, "Owner fee must be less than 10000");
        require(
            _feeReceiver != address(0),
            "Fee receiver cannot be zero address"
        );
        liquidityLockerAddr = _liquidityLocker;
        ownerFee = _ownerFee;
        feeReceiver = _feeReceiver;
    }

    function _authorizeUpgrade(address newImplementation)
        internal
        onlyOwner
        override
    {}

    @account(stateAccount)
    function setOwnerFee(uint64 _ownerFee) external onlyOwner {
        require(_ownerFee < 10000, "Owner fee must be less than 10000");
        ownerFee = _ownerFee;
    }

    @account(stateAccount)
    function setFeeReceiver(address _feeReceiver) external onlyOwner {
        require(
            _feeReceiver != address(0),
            "Fee receiver cannot be zero address"
        );
        feeReceiver = _feeReceiver;
    }

    function _checkLiquidityOwner(
        address expectedOwner,
        address lpToken,
        uint64 index
    ) internal view returns (bool) {
        return true;
    }

    @account(stateAccount)
    @account(liquidityLockerAccount)
    @account(userAccount)
    @account(lpTokenAccount)
    function checkLiquidityOwner(
        address expectedOwner,
        address lpToken,
        uint64 index
    ) external view returns (bool) {
        return _checkLiquidityOwner(expectedOwner, lpToken, index);
    }

    @account(stateAccount)
    function getUserDeals(
        address _address
    ) external view returns (uint64[] memory) {
        return userDeals[_address];
    }

    @account(stateAccount)
    function getUserAuction(
        address _address
    ) external view returns (uint64[] memory) {
        return userAuction[_address];
    }

    @mutableSigner(payer)
    @account(stateAccount)
    @account(liquidityLockerAccount)
    @account(lpTokenAccount)
    function initializeDeal(
        address lpToken,
        uint64 lockIndex,
        uint64 dealAmount,
        uint64 interestRate,
        uint64 loanDuration
    ) external {
        require(loanDuration > 0, "Loan duration must be greater than 0");
        require(
            _checkLiquidityOwner(tx.accounts.payer.key, lpToken, lockIndex),
            "User does not owner of this lock"
        );
        require(interestRate > 0, "interestRate must be greater than 0");
        require(dealAmount > 0, "dealAmount must be greater than 0");

        uint64 lockId = lockIndex;
        require(!activeDealLiquidityLockId[lpToken][lockId], "Can only initialize deals with unique locks");
        activeDealLiquidityLockId[lpToken][lockId] = true;

        deals[nextDealId] = Deal({
            borrower: tx.accounts.payer.key,
            lpToken: lpToken,
            lockIndex: lockIndex,
            dealAmount: dealAmount,
            interestRate: interestRate,
            loanDuration: loanDuration,
            startTime: 0,
            lender: address(0),
            isRepaid: false,
            isActive: false,
            collateralClaimed: false
        });

        emit DealInitialized(
            nextDealId,
            tx.accounts.payer.key,
            lpToken,
            lockIndex,
            dealAmount,
            interestRate,
            loanDuration
        );

        userDeals[tx.accounts.payer.key].push(nextDealId);

        nextDealId++;
    }

    @signer(activator)
    @account(stateAccount)
    @account(liquidityLockerAccount)
    function activateDeal(uint64 dealId) external {
        Deal storage deal = deals[dealId];
        require(deal.borrower != address(0), "Deal is empty");
        require(
            _checkLiquidityOwner(tx.accounts.stateAccount.key, deal.lpToken, deal.lockIndex),
            "Contract does not owner of this liquidity"
        );
        deal.isActive = true;
        emit DealActivated(dealId, tx.accounts.activator.key);
    }

    @mutableSigner(payer)
    @account(stateAccount)
    @account(feeReceiverAccount)
    @account(borrowerAccount)
    function makeDeal(uint64 dealId) external nonReentrant {
        Deal storage deal = deals[dealId];
        require(deal.isActive, "Deal inactive");
        require(deal.lender == address(0), "Deal already has a lender");
        require(
            deal.borrower != tx.accounts.payer.key,
            "Borrower cannot make loan for himself"
        );

        deal.lender = tx.accounts.payer.key;
        deal.startTime = block.timestamp;

        emit DealMade(dealId, tx.accounts.payer.key);
    }

    @signer(caller)
    @account(stateAccount)
    @account(liquidityLockerAccount)
    function cancelDeal(uint64 dealId) external {
        Deal storage deal = deals[dealId];
        require(deal.borrower == tx.accounts.caller.key, "Caller not lock owner");
        require(deal.lender == address(0), "Cannot cancel processing deal");
        uint64 lockId = deal.lockIndex;
        activeDealLiquidityLockId[deal.lpToken][lockId] = false;
        delete deals[dealId];
    }

    @mutableSigner(payer)
    @account(stateAccount)
    @account(liquidityLockerAccount)
    @account(lenderAccount)
    function repayLoan(uint64 dealId) external nonReentrant {
        Deal storage deal = deals[dealId];
        uint64 repayAmount = deal.dealAmount +
            (deal.dealAmount * deal.interestRate) /
            10000;
        require(!deal.isRepaid, "Deal already repaid");
        require(tx.accounts.payer.key == deal.borrower, "Sender is not a borrower");
        require(deal.lender != address(0), "Nothing to repay");
        require(
            deal.startTime + deal.loanDuration > block.timestamp,
            "Loan duration exceed"
        );
        deal.isRepaid = true;
        uint64 lockId = deal.lockIndex;
        activeDealLiquidityLockId[deal.lpToken][lockId] = false;
        emit LoanRepaid(dealId, tx.accounts.payer.key);
    }

    @signer(caller)
    @account(stateAccount)
    @account(liquidityLockerAccount)
    function claimCollateral(uint64 dealId) external nonReentrant {
        Deal storage deal = deals[dealId];
        require(deal.lender == tx.accounts.caller.key, "Caller is not lender");
        require(!deal.collateralClaimed, "Already claimed");
        require(
            deal.startTime + deal.loanDuration < block.timestamp,
            "Deal is active yet"
        );
        uint64 lockId = deal.lockIndex;
        activeDealLiquidityLockId[deal.lpToken][lockId] = false;
        deal.collateralClaimed = true;
        emit CollateralClaimed(dealId, tx.accounts.caller.key);
    }

    @mutableSigner(payer)
    @account(stateAccount)
    @account(liquidityLockerAccount)
    @account(lpTokenAccount)
    function startAuction(
        address lpToken,
        uint64 lockIndex,
        uint64 startPrice,
        uint64 imeddiatelySellPrice,
        uint64 bidStep,
        uint64 duration,
        bool immediatelySell
    ) external {
        require(duration > 0, "Duration must be greater than 0");
        require(
            _checkLiquidityOwner(tx.accounts.payer.key, lpToken, lockIndex),
            "User does not owner of this lock"
        );
        require(
            imeddiatelySellPrice > 0,
            "imeddiatelySellPrice must be positive number"
        );

        uint64 lockId = lockIndex;
        require(!activeDealLiquidityLockId[lpToken][lockId], "Can only initialize deals with unique locks");
        activeDealLiquidityLockId[lpToken][lockId] = true;

        auctions[nextAuctionId] = Auction({
            owner: tx.accounts.payer.key,
            highestBidOwner: address(0),
            lpToken: lpToken,
            lockIndex: lockIndex,
            startPrice: startPrice,
            imeddiatelySellPrice: imeddiatelySellPrice,
            bidStep: bidStep,
            duration: duration,
            startTime: block.timestamp,
            isActive: false,
            isFinishedImmediately: false,
            immediatelySell: immediatelySell,
            isRewardClaimed: false
        });
        emit AuctionStarted(
            nextAuctionId,
            tx.accounts.payer.key,
            lpToken,
            lockIndex,
            startPrice,
            imeddiatelySellPrice,
            bidStep,
            duration,
            immediatelySell
        );

        userAuction[tx.accounts.payer.key].push(nextAuctionId);

        nextAuctionId++;
    }

    @signer(activator)
    @account(stateAccount)
    @account(liquidityLockerAccount)
    function activateAuction(uint64 auctionId) external {
        Auction storage auction = auctions[auctionId];
        require(!auction.isActive, "Auction already active");
        require(auction.owner != address(0), "Auction is empty");
        require(
            _checkLiquidityOwner(
                tx.accounts.stateAccount.key,
                auction.lpToken,
                auction.lockIndex
            ),
            "Contract does not owner of this liquidity"
        );
        auction.isActive = true;
        auction.startTime = block.timestamp;
        emit AuctionActivated(auctionId, tx.accounts.activator.key);
    }

    @mutableSigner(payer)
    @account(stateAccount)
    @account(liquidityLockerAccount)
    @account(feeReceiverAccount)
    @account(auctionOwnerAccount)
    function immediatelyBuy(uint64 auctionId) external nonReentrant {
        Auction storage auction = auctions[auctionId];
        require(
            auction.immediatelySell,
            "Immediately selling is disabled for this lottery"
        );
        require(auction.owner != tx.accounts.payer.key, "Sender is auction owner");
        require(
            !auction.isFinishedImmediately &&
                auction.isActive &&
                auction.startTime + auction.duration > block.timestamp,
            "Auction inactive"
        );
        auction.isFinishedImmediately = true;
        auction.highestBidOwner = address(0);
        uint64 lockId = auction.lockIndex;
        activeDealLiquidityLockId[auction.lpToken][lockId] = false;

        emit ImmediatelyBought(auctionId, 0, block.timestamp);
    }

    @mutableSigner(payer)
    @account(stateAccount)
    function makeBid(uint64 auctionId) external {
        Auction storage auction = auctions[auctionId];
        require(
            !auction.isFinishedImmediately &&
                auction.isActive &&
                auction.startTime + auction.duration > block.timestamp,
            "Auction inactive"
        );
        require(auction.owner != tx.accounts.payer.key, "Sender is auction owner");
        bids[auctionId][tx.accounts.payer.key] += 1;
        auction.highestBidOwner = tx.accounts.payer.key;
        emit BidMade(auctionId, tx.accounts.payer.key, 1, block.timestamp);
    }

    @signer(caller)
    @account(stateAccount)
    @account(liquidityLockerAccount)
    function withdrawAuctionLiquidity(uint64 auctionId) external {
        Auction storage auction = auctions[auctionId];
        require(
            auction.startTime + auction.duration < block.timestamp,
            "Auction is active yet"
        );
        require(
            auction.highestBidOwner == address(0) &&
                !auction.isFinishedImmediately,
            "Not claimable"
        );
        require(tx.accounts.caller.key == auction.owner, "Caller is not auction owner");

        uint64 lockId = auction.lockIndex;
        activeDealLiquidityLockId[auction.lpToken][lockId] = false;
    }

    @signer(caller)
    @account(stateAccount)
    @account(liquidityLockerAccount)
    function claimAuction(uint64 auctionId) external nonReentrant {
        Auction memory auction = auctions[auctionId];
        require(
                auction.startTime + auction.duration < block.timestamp,
            "Auction is active yet"
        );
        require(
            tx.accounts.caller.key == auction.highestBidOwner &&
                !auction.isFinishedImmediately,
            "Not eligible for claim"
        );
        require(!auctionClaimed[auctionId], "Already claimed");
        uint64 lockId = auction.lockIndex;
        activeDealLiquidityLockId[auction.lpToken][lockId] = false;
        auctionClaimed[auctionId] = true;
        emit AuctionWon(auctionId, tx.accounts.caller.key);
    }

    @mutableSigner(payer)
    @account(stateAccount)
    @account(feeReceiverAccount)
    function claimAuctionReward(uint64 auctionId) external nonReentrant {
        Auction storage auction = auctions[auctionId];
        require(
            !auction.isFinishedImmediately &&
                auction.startTime + auction.duration < block.timestamp,
            "Auction active yet"
        );
        require(tx.accounts.payer.key == auction.owner && !auction.isRewardClaimed, "Not eligible for claim");
        uint64 bidAmount = bids[auctionId][auction.highestBidOwner];

        require(bidAmount > 0, "Nothing to claim");

        auction.isRewardClaimed = true;
        emit AuctionRewardClaimed(
            auctionId,
            tx.accounts.payer.key,
            bidAmount,
            block.timestamp
        );
    }

    @mutableSigner(payer)
    @account(stateAccount)
    function withdrawBid(uint64 auctionId) external nonReentrant {
        Auction storage auction = auctions[auctionId];
        uint64 bidAmount = bids[auctionId][tx.accounts.payer.key];
        require(
            tx.accounts.payer.key != auction.highestBidOwner && bidAmount > 0,
            "No eligible to withdraw"
        );
        bids[auctionId][tx.accounts.payer.key] = 0;
        emit BidWithdrawn(auctionId, tx.accounts.payer.key, bidAmount, block.timestamp);
    }
}