import 'solana';

contract CoreAccess {
    address public admin;
    bool private _coreAccessInitialized;

    @payer(payer)
    @space(128)
    constructor(address admin_) {
        if (admin_ != address(0)) {
            admin = admin_;
            _coreAccessInitialized = true;
        }
    }

    function _initializeCoreAccess(address admin_) internal {
        require(!_coreAccessInitialized);
        _coreAccessInitialized = true;
        admin = admin_;
    }

    modifier onlyAdmin() {
        require(tx.accounts.feePayer.key == admin);
        _;
    }

    modifier onlyRole(bytes32) {
        _;
    }
}

interface IFeeManager {}

library FixedPoint {
    uint64 constant BPS = 10000;
}

library Roles {
    bytes32 constant FEE_CONTROLLER = "FEE_CONTROLLER";
    bytes32 constant CURATOR = "CURATOR";
}

@program_id("FeeManager111111111111111111111111111111111")
contract FeeManager is CoreAccess, IFeeManager {
    uint64 public constant INITIAL_SHARE_PRICE = 1e18;
    address public shareToken;
    uint64 public annualManagementFeeBps;
    uint64 public performanceFeeBps;
    uint64 public hurdleBps;
    uint64 public highWaterMark;
    uint64 public lastPerformanceSettleTimestamp;
    uint64 public performanceSettleInterval;
    uint64 public unclaimedManagementFeeShares;
    uint64 public claimedManagementFeeShares;
    uint64 public unclaimedPerformanceFeeShares;
    uint64 public claimedPerformanceFeeShares;
    uint64 public lastAccrualTimestamp;
    bool private _feeManagerInitialized;

    event AccrualStarted(uint64 timestamp);
    event ManagementFeeAccrued(uint64 fromTimestamp, uint64 toTimestamp, uint64 shares);
    event ManagementFeeClaimed(address recipient, uint64 shares);
    event PerformanceFeeClaimed(address recipient, uint64 shares);
    event PerformanceFeeSettled(
        uint64 shares,
        uint64 currentSharePrice,
        uint64 threshold,
        uint64 newHighWaterMark
    );
    event FeeConfigSet(uint64 annualManagementFeeBps, uint64 performanceFeeBps, uint64 hurdleBps);
    event PerformanceSettleIntervalSet(uint64 interval);

    @payer(payer)
    @space(512)
    constructor(
        address admin,
        address shareToken_,
        uint64 annualManagementFeeBps_,
        uint64 performanceFeeBps_,
        uint64 hurdleBps_,
        uint64 highWaterMark_
    ) CoreAccess(admin) {
        if (admin != address(0)) {
            _initializeFeeManager(
                shareToken_, annualManagementFeeBps_, performanceFeeBps_, hurdleBps_, highWaterMark_
            );
        }
    }

    @mutableSigner(feePayer)
    function initialize(
        address admin,
        address shareToken_,
        uint64 annualManagementFeeBps_,
        uint64 performanceFeeBps_,
        uint64 hurdleBps_,
        uint64 highWaterMark_
    ) external {
        _initializeCoreAccess(admin);
        _initializeFeeManager(
            shareToken_, annualManagementFeeBps_, performanceFeeBps_, hurdleBps_, highWaterMark_
        );
    }

    function _initializeFeeManager(
        address shareToken_,
        uint64 annualManagementFeeBps_,
        uint64 performanceFeeBps_,
        uint64 hurdleBps_,
        uint64 highWaterMark_
    ) internal {
        require(!_feeManagerInitialized);
        require(shareToken_ != address(0));
        _feeManagerInitialized = true;
        shareToken = shareToken_;
        annualManagementFeeBps = annualManagementFeeBps_;
        performanceFeeBps = performanceFeeBps_;
        hurdleBps = hurdleBps_;
        highWaterMark = highWaterMark_;
    }

    @mutableSigner(feePayer)
    @account(clockSysvar)
    function setFeeConfig(
        uint64 annualBps,
        uint64 performanceBps,
        uint64 hurdleBps_,
        uint64 totalAssetsValue,
        uint64 effectiveSupply
    ) external onlyAdmin returns (uint64 managementFeeShares) {
        require(annualBps <= 2000 && performanceBps <= 5000);
        require(hurdleBps_ <= FixedPoint.BPS);
        if (effectiveSupply > 0) {
            managementFeeShares = _accrueManagementFee(totalAssetsValue, effectiveSupply);
        }
        annualManagementFeeBps = annualBps;
        performanceFeeBps = performanceBps;
        hurdleBps = hurdleBps_;
        emit FeeConfigSet(annualBps, performanceBps, hurdleBps_);
    }

    @mutableSigner(feePayer)
    function setPerformanceSettleInterval(uint64 interval) external onlyAdmin {
        performanceSettleInterval = interval;
        emit PerformanceSettleIntervalSet(interval);
    }

    @account(clockSysvar)
    function startAccrual() external onlyRole(Roles.FEE_CONTROLLER) {
        if (lastAccrualTimestamp == 0) {
            lastAccrualTimestamp = block.timestamp;
            emit AccrualStarted(block.timestamp);
        }
    }

    @account(clockSysvar)
    function accrueManagementFee(uint64 totalAssetsValue, uint64 effectiveSupply)
        external
        onlyRole(Roles.FEE_CONTROLLER)
        returns (uint64 shares)
    {
        shares = _accrueManagementFee(totalAssetsValue, effectiveSupply);
    }

    function _accrueManagementFee(uint64 totalAssetsValue, uint64 effectiveSupply)
        internal
        returns (uint64 shares)
    {
        if (lastAccrualTimestamp == 0) {
            lastAccrualTimestamp = block.timestamp;
            emit AccrualStarted(block.timestamp);
            return 0;
        }
        uint64 fromTimestamp = lastAccrualTimestamp;
        uint64 elapsed = block.timestamp - fromTimestamp;
        lastAccrualTimestamp = block.timestamp;

        if (elapsed == 0 || totalAssetsValue == 0 || effectiveSupply == 0 || annualManagementFeeBps == 0) {
            emit ManagementFeeAccrued(fromTimestamp, block.timestamp, 0);
            return 0;
        }
        uint64 feeAssets = totalAssetsValue * annualManagementFeeBps * elapsed / FixedPoint.BPS / 31536000;
        shares = _feeSharesFromAssets(feeAssets, totalAssetsValue, effectiveSupply);
        unclaimedManagementFeeShares += shares;
        emit ManagementFeeAccrued(fromTimestamp, block.timestamp, shares);
    }

    @mutableSigner(feePayer)
    @mutableAccount(shareTokenAccount)
    function claimManagementFee() external onlyRole(Roles.CURATOR) returns (uint64 shares) {
        shares = unclaimedManagementFeeShares;
        unclaimedManagementFeeShares = 0;
        claimedManagementFeeShares += shares;
        emit ManagementFeeClaimed(tx.accounts.feePayer.key, shares);
    }

    @mutableSigner(feePayer)
    @mutableAccount(shareTokenAccount)
    function claimPerformanceFee() external onlyRole(Roles.CURATOR) returns (uint64 shares) {
        shares = unclaimedPerformanceFeeShares;
        unclaimedPerformanceFeeShares = 0;
        claimedPerformanceFeeShares += shares;
        emit PerformanceFeeClaimed(tx.accounts.feePayer.key, shares);
    }

    @mutableSigner(feePayer)
    @mutableAccount(shareTokenAccount)
    function claimAllFees() external onlyRole(Roles.CURATOR) returns (uint64 shares) {
        shares = unclaimedManagementFeeShares + unclaimedPerformanceFeeShares;
        if (unclaimedManagementFeeShares > 0) {
            claimedManagementFeeShares += unclaimedManagementFeeShares;
            emit ManagementFeeClaimed(tx.accounts.feePayer.key, unclaimedManagementFeeShares);
            unclaimedManagementFeeShares = 0;
        }
        if (unclaimedPerformanceFeeShares > 0) {
            claimedPerformanceFeeShares += unclaimedPerformanceFeeShares;
            emit PerformanceFeeClaimed(tx.accounts.feePayer.key, unclaimedPerformanceFeeShares);
            unclaimedPerformanceFeeShares = 0;
        }
    }

    function previewPerformanceFee(uint64 totalAssetsValue, uint64 effectiveSupply)
        public
        view
        returns (uint64 currentSharePrice, uint64 threshold, uint64 feeShares)
    {
        if (totalAssetsValue == 0 || effectiveSupply == 0 || performanceFeeBps == 0) {
            return (0, _performanceThreshold(), 0);
        }
        currentSharePrice = _sharePrice(totalAssetsValue, effectiveSupply);
        threshold = _performanceThreshold();
        if (currentSharePrice <= threshold) return (currentSharePrice, threshold, 0);

        uint64 excessPerShare = currentSharePrice - threshold;
        uint64 totalExcessAssets = excessPerShare * effectiveSupply / 1e18;
        uint64 feeAssets = totalExcessAssets * performanceFeeBps / FixedPoint.BPS;
        feeShares = _feeSharesFromAssets(feeAssets, totalAssetsValue, effectiveSupply);
    }

    @mutableSigner(feePayer)
    @account(clockSysvar)
    function settlePerformanceFee(uint64 totalAssetsValue, uint64 effectiveSupply)
        external
        onlyRole(Roles.FEE_CONTROLLER)
        returns (uint64 shares, uint64 newHighWaterMark)
    {
        if (lastPerformanceSettleTimestamp != 0 && performanceSettleInterval > 0) {
            require(
                block.timestamp >= lastPerformanceSettleTimestamp + performanceSettleInterval
            );
        }
        (uint64 currentSharePrice, uint64 threshold, uint64 feeShares) =
            previewPerformanceFee(totalAssetsValue, effectiveSupply);
        shares = feeShares;
        unclaimedPerformanceFeeShares += shares;

        if (shares > 0) {
            uint64 postFeeSharePrice = _sharePrice(totalAssetsValue, effectiveSupply + shares);
            if (postFeeSharePrice > highWaterMark) {
                highWaterMark = postFeeSharePrice;
            }
            lastPerformanceSettleTimestamp = block.timestamp;
        }
        newHighWaterMark = highWaterMark;

        emit PerformanceFeeSettled(shares, currentSharePrice, threshold, newHighWaterMark);
    }

    function effectiveTotalSupply(uint64 totalSupply) external view returns (uint64) {
        return totalSupply + uncollectedFeeInShares();
    }

    function uncollectedFeeInShares() public view returns (uint64) {
        return unclaimedManagementFeeShares + unclaimedPerformanceFeeShares;
    }

    function _performanceThreshold() internal view returns (uint64 threshold) {
        uint64 hurdleSharePrice = INITIAL_SHARE_PRICE * (FixedPoint.BPS + hurdleBps) / FixedPoint.BPS;
        threshold = highWaterMark > hurdleSharePrice ? highWaterMark : hurdleSharePrice;
    }

    function _sharePrice(uint64 totalAssetsValue, uint64 effectiveSupply) internal pure returns (uint64) {
        return totalAssetsValue * 1e18 / effectiveSupply;
    }

    function _feeSharesFromAssets(uint64 feeAssets, uint64 totalAssetsValue, uint64 effectiveSupply)
        internal
        pure
        returns (uint64)
    {
        if (feeAssets == 0) return 0;
        require(feeAssets < totalAssetsValue);
        return feeAssets * effectiveSupply / (totalAssetsValue - feeAssets);
    }
}