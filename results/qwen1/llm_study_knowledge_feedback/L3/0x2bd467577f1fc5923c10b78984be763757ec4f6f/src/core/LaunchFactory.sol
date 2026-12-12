import 'solana';

interface IERC20 {
    function transferFrom(address from, address to, uint64 amount) external returns (bool);
}

interface IPresaleManager {
    @account(presaleAddr)
    function setVestingConfig(address[] calldata recipients, uint64[] calldata amounts) external;
    @account(presaleAddr)
    function initialize(
        address token,
        address feeDistributor,
        address vesting,
        address lpStaking,
        address router,
        address raiseToken,
        address dexFactory,
        uint64 duration,
        uint64 presalePercent,
        uint64 graduation,
        bool hasDelay
    ) external;
}

interface IBoardwalkToken {
    @account(tokenAddr)
    function initialize(
        string calldata name,
        string calldata ticker,
        uint64 totalFeeBps,
        uint64 antiWhaleTaxBps,
        uint64 antiWhaleDuration,
        address feeDistributor,
        address presale,
        address[] calldata exemptAddresses
    ) external;
}

interface IFeeDistributor {
    struct InitParams {
        address token;
        address lpStaking;
        address feeCollector;
        address integratorCollector;
        address router;
        address raiseToken;
        address[] issuerRecipients;
        uint64[] issuerSplits;
        address referrer;
        uint64 issuerBps;
        uint64 boardwalkBps;
        uint64 lpIncentiveBps;
        uint64 referrerBps;
        uint64 integratorBps;
    }
    @account(feeDistributorAddr)
    function initialize(IFeeDistributor.InitParams calldata params) external;
}

interface ILPStaking {
    @account(lpStakingAddr)
    function setInitializer(address presale) external;
}

interface IVestingStream {
    @account(vestingAddr)
    function setInitializer(address presale, address issuer) external;
}

@program_id("LaunchFctry1111111111111111111111111111111")
contract LaunchFactory {
    enum LaunchPath {
        EXPRESS,
        ADVANCED
    }

    struct LaunchConfig {
        string name;
        string ticker;
        string category;
        string description;
        LaunchPath path;
        uint64 presalePercent;
        address[] vestingRecipients;
        uint64[] vestingPercents;
        string[] vestingLabels;
        address referrer;
        address[] issuerFeeRecipients;
        uint64[] issuerFeeSplits;
        string[] issuerFeeLabels;
    }

    struct LaunchInfo {
        address token;
        address feeDistributor;
        address presaleManager;
        address vestingStream;
        address lpStaking;
        address issuer;
        LaunchPath path;
        uint32 createdAt;
    }

    struct FeeBpsDefaults {
        uint64 issuer;
        uint64 boardwalk;
        uint64 incentive;
        uint64 referrer;
        uint64 total;
    }

    uint64 private constant MAX_BMX_BURN = 200;
    uint64 private constant MAX_FEE_RECIPIENTS = 4;
    uint64 private constant MAX_VESTING_RECIPIENTS = 5;
    uint64 private constant MIN_ADVANCED_DURATION = 2 days;
    uint64 private constant MAX_ADVANCED_DURATION = 14 days;

    uint64 private constant PRESALE_RANGE_FLOOR = 500;
    uint64 private constant PRESALE_RANGE_CEILING = 5000;
    uint64 private constant PRESALE_STEP = 500;

    uint64 private constant MIN_ISSUER_BPS = 10;
    uint64 private constant MAX_ISSUER_BPS = 80;
    uint64 private constant MIN_BOARDWALK_BPS = 10;
    uint64 private constant MAX_BOARDWALK_BPS = 50;
    uint64 private constant MAX_INCENTIVE_BPS = 50;
    uint64 private constant MAX_REFERRER_BPS = 10;
    uint64 private constant MAX_INTEGRATOR_BPS = 50;

    uint64 private constant MIN_ANTI_WHALE_TAX_BPS = 500;
    uint64 private constant MAX_ANTI_WHALE_TAX_BPS = 4000;
    uint64 private constant MIN_ANTI_WHALE_DURATION = 5 minutes;
    uint64 private constant MAX_ANTI_WHALE_DURATION = 90 minutes;
    uint64 private constant MAX_DISCOUNT_BPS = 10000;
    uint64 private constant BPS_DENOMINATOR = 10000;

    address public constant DEAD_ADDRESS = address(0);

    bytes32 public constant ACTION_SET_BMX_BURN = keccak256("SET_BMX_BURN");
    bytes32 public constant ACTION_SET_GRADUATION_EXPRESS = keccak256("SET_GRADUATION_EXPRESS");
    bytes32 public constant ACTION_SET_GRADUATION_ADVANCED = keccak256("SET_GRADUATION_ADVANCED");
    bytes32 public constant ACTION_SET_EXPRESS_DURATION = keccak256("SET_EXPRESS_DURATION");
    bytes32 public constant ACTION_SET_ADVANCED_DURATION = keccak256("SET_ADVANCED_DURATION");
    bytes32 public constant ACTION_SET_FEE_DEFAULTS = keccak256("SET_FEE_DEFAULTS");
    bytes32 public constant ACTION_SET_PRESALE_RANGE = keccak256("SET_PRESALE_RANGE");
    bytes32 public constant ACTION_SET_FEE_COLLECTOR = keccak256("SET_FEE_COLLECTOR");
    bytes32 public constant ACTION_SET_NFT_COLLECTION = keccak256("SET_NFT_COLLECTION");
    bytes32 public constant ACTION_SET_MEMBER_LAUNCH_DISCOUNT = keccak256("SET_MEMBER_LAUNCH_DISCOUNT");
    bytes32 public constant ACTION_SET_ANTI_WHALE = keccak256("SET_ANTI_WHALE");

    address public TOKEN_IMPL;
    address public FEE_DISTRIBUTOR_IMPL;
    address public PRESALE_IMPL;
    address public VESTING_IMPL;
    address public LP_STAKING_IMPL;
    address public BMX;
    address public RAISE_TOKEN;
    address public BOARDWALK_ROUTER;
    address public BOARDWALK_DEX_FACTORY;
    address public BOARDWALK_LP_MANAGER;
    address public INTEGRATOR_COLLECTOR;
    uint64 public INTEGRATOR_BPS;

    address public boardwalkFeeCollector;
    address public owner;
    address public pendingOwner;
    address public nftCollection;

    uint64 public bmxBurnAmount;
    uint64 public expressDuration;
    uint64 public advancedDuration;
    uint64 public minPresalePercent = 2500;
    uint64 public maxPresalePercent = 5000;
    uint64 public graduationExpress;
    uint64 public graduationAdvanced;
    uint64 public memberLaunchDiscountBps;
    uint64 public antiWhaleTaxBps;
    uint64 public antiWhaleDuration;

    FeeBpsDefaults private _feeBpsDefaults;

    mapping(address => LaunchInfo) public launches;
    address[] public allLaunches;

    event LaunchCreated(
        address token,
        address issuer,
        string name,
        string ticker,
        string category,
        string description,
        LaunchPath path,
        string[] issuerFeeLabels,
        string[] vestingLabels
    );
    event BmxBurnAmountChanged(uint64 oldAmount, uint64 newAmount);
    event GraduationThresholdChanged(LaunchPath path, uint64 oldThreshold, uint64 newThreshold);
    event PresaleDurationChanged(LaunchPath path, uint64 oldDuration, uint64 newDuration);
    event FeeDefaultsChanged(uint64 issuer, uint64 boardwalk, uint64 incentive, uint64 referrer);
    event PresaleRangeChanged(uint64 oldMin, uint64 oldMax, uint64 newMin, uint64 newMax);
    event FeeCollectorChanged(address oldCollector, address newCollector);
    event MemberLaunchDiscountChanged(uint64 oldDiscount, uint64 newDiscount);
    event AntiWhaleConfigChanged(uint64 oldTaxBps, uint64 oldDuration, uint64 newTaxBps, uint64 newDuration);

    struct DeployParams {
        address tokenImpl;
        address feeDistributorImpl;
        address presaleImpl;
        address vestingImpl;
        address lpStakingImpl;
        address bmx;
        address raiseToken;
        address boardwalkRouter;
        address boardwalkDexFactory;
        address boardwalkLpManager;
        address boardwalkFeeCollector;
        address integratorCollector;
        uint64 integratorBps;
        uint64 bmxBurnAmount;
        uint64 graduationExpress;
        uint64 graduationAdvanced;
        uint64 expressDuration;
        uint64 advancedDuration;
        uint64 antiWhaleTaxBps;
        uint64 antiWhaleDuration;
        FeeBpsDefaults feeBps;
        address nftCollection;
        uint64 memberLaunchDiscountBps;
    }

    @payer(payer)
    constructor(
        address _owner,
        DeployParams memory p
    ) {
        owner = _owner;
        TOKEN_IMPL = p.tokenImpl;
        FEE_DISTRIBUTOR_IMPL = p.feeDistributorImpl;
        PRESALE_IMPL = p.presaleImpl;
        VESTING_IMPL = p.vestingImpl;
        LP_STAKING_IMPL = p.lpStakingImpl;
        BMX = p.bmx;
        RAISE_TOKEN = p.raiseToken;
        BOARDWALK_ROUTER = p.boardwalkRouter;
        BOARDWALK_DEX_FACTORY = p.boardwalkDexFactory;
        BOARDWALK_LP_MANAGER = p.boardwalkLpManager;
        boardwalkFeeCollector = p.boardwalkFeeCollector;
        require(p.bmxBurnAmount <= MAX_BMX_BURN, "burn out of range");
        bmxBurnAmount = p.bmxBurnAmount;
        require(p.graduationExpress > 0 && p.graduationAdvanced > 0, "zero graduation");
        graduationExpress = p.graduationExpress;
        graduationAdvanced = p.graduationAdvanced;
        require(p.expressDuration > 0, "invalid duration");
        require(p.advancedDuration >= MIN_ADVANCED_DURATION && p.advancedDuration <= MAX_ADVANCED_DURATION, "invalid duration");
        expressDuration = p.expressDuration;
        advancedDuration = p.advancedDuration;

        require(p.integratorBps <= MAX_INTEGRATOR_BPS, "invalid fee defaults");
        require((p.integratorBps > 0) == (p.integratorCollector != address(0)), "integrator mismatch");
        INTEGRATOR_BPS = p.integratorBps;
        INTEGRATOR_COLLECTOR = p.integratorCollector;

        _validateFeeDefaults(p.feeBps);
        _feeBpsDefaults = p.feeBps;

        _validateAntiWhale(p.antiWhaleTaxBps, p.antiWhaleDuration);
        antiWhaleTaxBps = p.antiWhaleTaxBps;
        antiWhaleDuration = p.antiWhaleDuration;

        _validateDistinctRoles(p.integratorCollector, p.boardwalkFeeCollector, p.boardwalkLpManager);

        require(p.memberLaunchDiscountBps <= MAX_DISCOUNT_BPS, "discount out of range");
        memberLaunchDiscountBps = p.memberLaunchDiscountBps;
        nftCollection = p.nftCollection;
    }

    function currentFeeBps()
        external
        view
        returns (
            uint64 issuer,
            uint64 boardwalk,
            uint64 incentive,
            uint64 referrer,
            uint64 integratorBps,
            uint64 total
        )
    {
        FeeBpsDefaults memory d = _feeBpsDefaults;
        return (d.issuer, d.boardwalk, d.incentive, d.referrer, INTEGRATOR_BPS, d.total);
    }

    function launchCount() external view returns (uint64) {
        return uint64(allLaunches.length);
    }

    function isLaunchToken(
        address token
    ) external view returns (bool) {
        return launches[token].token != address(0);
    }

    @mutableSigner(issuerAccount)
    function createLaunch(
        LaunchConfig calldata config
    ) external returns (address tokenAddr) {
        _validateConfig(config);

        uint64 effectiveBurn = _effectiveCost(bmxBurnAmount, memberLaunchDiscountBps, issuerAccount.key);
        if (effectiveBurn > 0) {
            IERC20(BMX).transferFrom(issuerAccount.key, DEAD_ADDRESS, effectiveBurn);
        }

        tokenAddr = address(0);
        address feeDistributorAddr = address(0);
        address presaleAddr = address(0);
        address lpStakingAddr = address(0);
        address vestingAddr = address(0);

        _setVestingConfigIfAny(config, presaleAddr, config.presalePercent);

        LaunchInfo memory info = LaunchInfo({
            token: tokenAddr,
            feeDistributor: feeDistributorAddr,
            presaleManager: presaleAddr,
            vestingStream: vestingAddr,
            lpStaking: lpStakingAddr,
            issuer: issuerAccount.key,
            path: config.path,
            createdAt: uint32(block.timestamp)
        });

        launches[tokenAddr] = info;
        allLaunches.push(tokenAddr);

        emit LaunchCreated(
            tokenAddr,
            issuerAccount.key,
            config.name,
            config.ticker,
            config.category,
            config.description,
            config.path,
            config.issuerFeeLabels,
            config.vestingLabels
        );
    }

    function _setVestingConfigIfAny(
        LaunchConfig calldata config,
        address presaleAddr,
        uint64 presalePercent
    ) internal {
        if (config.vestingRecipients.length > 0) {
            (,,, uint64 issuerVestingTokens) = _computeAllocation(10_000_000_000, presalePercent);
            uint64[] memory vestingAmounts = _splitByBps(issuerVestingTokens, config.vestingPercents);
            IPresaleManager(presaleAddr).setVestingConfig(config.vestingRecipients, vestingAmounts);
        }
    }

    function _computeAllocation(uint64 totalSupply, uint64 presalePercent) internal pure returns (uint64, uint64, uint64, uint64) {
        uint64 presaleAmount = totalSupply * presalePercent / BPS_DENOMINATOR;
        uint64 remaining = totalSupply - presaleAmount;
        uint64 liquidity = remaining / 2;
        uint64 vesting = remaining - liquidity;
        return (presaleAmount, liquidity, vesting, vesting);
    }

    function _splitByBps(uint64 total, uint64[] memory bpsArray) internal pure returns (uint64[] memory amounts) {
        amounts = new uint64[](bpsArray.length);
        for (uint64 i = 0; i < bpsArray.length; i++) {
            amounts[i] = total * bpsArray[i] / BPS_DENOMINATOR;
        }
    }

    function _buildExemptList(
        address presaleAddr,
        address lpStakingAddr,
        address vestingAddr
    ) internal view returns (address[] memory exemptAddresses) {
        bool hasIntegrator = INTEGRATOR_BPS > 0;

        uint64 count = 4;
        if (vestingAddr != address(0)) count++;
        if (hasIntegrator) count++;

        exemptAddresses = new address[](count);
        exemptAddresses[0] = presaleAddr;
        exemptAddresses[1] = lpStakingAddr;
        exemptAddresses[2] = BOARDWALK_LP_MANAGER;
        exemptAddresses[3] = boardwalkFeeCollector;
        uint64 idx = 4;
        if (vestingAddr != address(0)) {
            exemptAddresses[idx] = vestingAddr;
            idx++;
        }
        if (hasIntegrator) {
            exemptAddresses[idx] = INTEGRATOR_COLLECTOR;
            idx++;
        }
    }

    function _validateConfig(
        LaunchConfig calldata config
    ) internal view {
        require(
            config.issuerFeeRecipients.length == config.issuerFeeSplits.length
                && config.issuerFeeRecipients.length == config.issuerFeeLabels.length,
            "array length mismatch"
        );
        require(
            config.vestingRecipients.length == config.vestingPercents.length
                && config.vestingRecipients.length == config.vestingLabels.length,
            "array length mismatch"
        );

        uint64 feeRecipientCount = uint64(config.issuerFeeRecipients.length);
        require(feeRecipientCount > 0 && feeRecipientCount <= MAX_FEE_RECIPIENTS, "too many recipients");

        uint64 feeSplitSum;
        for (uint64 i = 0; i < feeRecipientCount; i++) {
            require(config.issuerFeeRecipients[i] != address(0), "zero address");
            feeSplitSum += config.issuerFeeSplits[i];
        }
        require(feeSplitSum == BPS_DENOMINATOR, "invalid splits sum");

        if (config.path == LaunchPath.EXPRESS) {
            require(config.referrer == address(0), "referrer not allowed on express");
            require(config.vestingRecipients.length == 0, "vesting not allowed on express");
            require(feeRecipientCount == 1, "express requires one fee recipient");
        } else {
            uint64 pp = config.presalePercent;
            require(pp >= minPresalePercent && pp <= maxPresalePercent, "invalid presale percent");
            require(pp % PRESALE_STEP == 0, "presale percent not divisible by step");

            if (pp < 5000) {
                require(config.vestingRecipients.length > 0, "issuer vesting required");
            }
            if (pp == 5000) {
                require(config.vestingRecipients.length == 0, "vesting not allowed at full presale");
            }

            require(uint64(config.vestingRecipients.length) <= MAX_VESTING_RECIPIENTS, "too many vesting recipients");
            if (config.vestingRecipients.length > 0) {
                uint64 vestingSum;
                for (uint64 i = 0; i < config.vestingPercents.length; i++) {
                    vestingSum += config.vestingPercents[i];
                }
                require(vestingSum == BPS_DENOMINATOR, "invalid splits sum");
            }
        }
    }

    function _checkOwner() internal view {
        require(tx.accounts.dataAccount.key == owner, "not owner");
    }

    function _execute(bytes32, bytes32) internal view {
        _checkOwner();
    }

    function _effectiveCost(uint64 baseCost, uint64 discountBps, address) internal pure returns (uint64) {
        if (discountBps == 0 || baseCost == 0) return baseCost;
        uint64 discount = baseCost * discountBps / BPS_DENOMINATOR;
        if (discount >= baseCost) return 0;
        return baseCost - discount;
    }

    function executeSetBmxBurn(
        uint64 _amount
    ) external {
        _execute(ACTION_SET_BMX_BURN, keccak256(abi.encode(_amount)));
        require(_amount <= MAX_BMX_BURN, "burn out of range");
        emit BmxBurnAmountChanged(bmxBurnAmount, _amount);
        bmxBurnAmount = _amount;
    }

    function executeSetGraduation(
        LaunchPath path,
        uint64 _threshold
    ) external {
        bytes32 action = path == LaunchPath.EXPRESS ? ACTION_SET_GRADUATION_EXPRESS : ACTION_SET_GRADUATION_ADVANCED;
        _execute(action, keccak256(abi.encode(_threshold)));
        require(_threshold > 0, "zero graduation");
        if (path == LaunchPath.EXPRESS) {
            emit GraduationThresholdChanged(LaunchPath.EXPRESS, graduationExpress, _threshold);
            graduationExpress = _threshold;
        } else {
            emit GraduationThresholdChanged(LaunchPath.ADVANCED, graduationAdvanced, _threshold);
            graduationAdvanced = _threshold;
        }
    }

    function executeSetDuration(
        LaunchPath path,
        uint64 _duration
    ) external {
        bytes32 action = path == LaunchPath.EXPRESS ? ACTION_SET_EXPRESS_DURATION : ACTION_SET_ADVANCED_DURATION;
        _execute(action, keccak256(abi.encode(_duration)));
        if (path == LaunchPath.EXPRESS) {
            require(_duration > 0, "invalid duration");
            emit PresaleDurationChanged(LaunchPath.EXPRESS, expressDuration, _duration);
            expressDuration = _duration;
        } else {
            require(_duration >= MIN_ADVANCED_DURATION && _duration <= MAX_ADVANCED_DURATION, "invalid duration");
            emit PresaleDurationChanged(LaunchPath.ADVANCED, advancedDuration, _duration);
            advancedDuration = _duration;
        }
    }

    function executeSetFeeDefaults(
        FeeBpsDefaults calldata _feeBps
    ) external {
        _execute(ACTION_SET_FEE_DEFAULTS, keccak256(abi.encode(_feeBps)));
        _validateFeeDefaults(_feeBps);
        _feeBpsDefaults = _feeBps;
        emit FeeDefaultsChanged(_feeBps.issuer, _feeBps.boardwalk, _feeBps.incentive, _feeBps.referrer);
    }

    function executeSetPresaleRange(
        uint64 _min,
        uint64 _max
    ) external {
        _execute(ACTION_SET_PRESALE_RANGE, keccak256(abi.encode(_min, _max)));
        _validatePresaleRange(_min, _max);
        emit PresaleRangeChanged(minPresalePercent, maxPresalePercent, _min, _max);
        minPresalePercent = _min;
        maxPresalePercent = _max;
    }

    function executeSetFeeCollector(
        address _collector
    ) external {
        _execute(ACTION_SET_FEE_COLLECTOR, keccak256(abi.encode(_collector)));
        require(_collector != address(0), "zero address");
        require(_collector != INTEGRATOR_COLLECTOR && _collector != BOARDWALK_LP_MANAGER, "duplicate role");
        emit FeeCollectorChanged(boardwalkFeeCollector, _collector);
        boardwalkFeeCollector = _collector;
    }

    function executeSetNftCollection(
        address _nft
    ) external {
        _execute(ACTION_SET_NFT_COLLECTION, keccak256(abi.encode(_nft)));
        nftCollection = _nft;
    }

    function executeSetMemberLaunchDiscount(
        uint64 _bps
    ) external {
        _execute(ACTION_SET_MEMBER_LAUNCH_DISCOUNT, keccak256(abi.encode(_bps)));
        require(_bps <= MAX_DISCOUNT_BPS, "discount out of range");
        emit MemberLaunchDiscountChanged(memberLaunchDiscountBps, _bps);
        memberLaunchDiscountBps = _bps;
    }

    function executeSetAntiWhale(
        uint64 _taxBps,
        uint64 _duration
    ) external {
        _execute(ACTION_SET_ANTI_WHALE, keccak256(abi.encode(_taxBps, _duration)));
        _validateAntiWhale(_taxBps, _duration);
        emit AntiWhaleConfigChanged(antiWhaleTaxBps, antiWhaleDuration, _taxBps, _duration);
        antiWhaleTaxBps = _taxBps;
        antiWhaleDuration = _duration;
    }

    function _validateFeeDefaults(
        FeeBpsDefaults memory d
    ) internal view {
        require(d.total == d.issuer + d.boardwalk + d.incentive + INTEGRATOR_BPS, "invalid fee defaults");
        require(d.issuer >= MIN_ISSUER_BPS && d.issuer <= MAX_ISSUER_BPS, "invalid fee defaults");
        require(d.boardwalk >= MIN_BOARDWALK_BPS && d.boardwalk <= MAX_BOARDWALK_BPS, "invalid fee defaults");
        require(d.incentive <= MAX_INCENTIVE_BPS, "invalid fee defaults");
        require(d.referrer <= MAX_REFERRER_BPS, "invalid fee defaults");
        require(d.referrer <= d.boardwalk, "invalid fee defaults");
    }

    function _validateAntiWhale(
        uint64 taxBps,
        uint64 duration
    ) internal pure {
        require(taxBps >= MIN_ANTI_WHALE_TAX_BPS && taxBps <= MAX_ANTI_WHALE_TAX_BPS, "invalid anti whale");
        require(duration >= MIN_ANTI_WHALE_DURATION && duration <= MAX_ANTI_WHALE_DURATION, "invalid anti whale");
    }

    function _validateDistinctRoles(
        address integratorCollectorAddr,
        address feeCollectorAddr,
        address lpManagerAddr
    ) internal pure {
        if (integratorCollectorAddr != address(0)) {
            require(integratorCollectorAddr != feeCollectorAddr && integratorCollectorAddr != lpManagerAddr, "duplicate role");
        }
        require(feeCollectorAddr != lpManagerAddr, "duplicate role");
    }

    function _validatePresaleRange(
        uint64 _min,
        uint64 _max
    ) internal pure {
        require(
            _min >= PRESALE_RANGE_FLOOR && _max <= PRESALE_RANGE_CEILING && _min <= _max && _min % PRESALE_STEP == 0
                && _max % PRESALE_STEP == 0,
            "invalid presale range"
        );
    }
}