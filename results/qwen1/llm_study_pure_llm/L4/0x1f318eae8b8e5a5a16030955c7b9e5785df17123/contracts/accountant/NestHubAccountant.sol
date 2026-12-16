// SPDX-License-Identifier: AGPL-3.0-only
pragma solidity ^0.8.0;

interface IRateProvider {
    function getRate() external view returns (uint256);
}

interface IERC20 {
    function totalSupply() external view returns (uint256);
    function balanceOf(address account) external view returns (uint256);
    function transfer(address to, uint256 amount) external returns (bool);
    function allowance(address owner, address spender) external view returns (uint256);
    function approve(address spender, uint256 amount) external returns (bool);
    function transferFrom(address from, address to, uint256 amount) external returns (bool);
}

abstract contract ERC20 is IERC20 {
    function decimals() public view virtual returns (uint8);
}

library Errors {
    error ZeroAddress();
    error InvalidRate();
    error TotalSupplyBelowLocal();
    error MinimumUpdateDelayNotPassed();
    error RateOutOfBounds();
    error OnlyCallableByNestShare();
    error Paused();
    error ZeroFeesOwed();
    error SameValue();
    error InsufficientBalance();
    error UpdateDelayTooLarge();
    error UpperBoundTooSmall();
    error LowerBoundTooLarge();
    error ManagementFeeTooLarge();
    error PerformanceFeeTooLarge();
    error HurdleRateTooLarge();
    error HoldbackRateTooLarge();
    error CrystallizationWindowTooLarge();
    error EpochsPerWindowTooLarge();
}

library SafeERC20 {
    function safeTransferFrom(IERC20 token, address from, address to, uint256 amount) internal {
        require(token.transferFrom(from, to, amount), "SafeERC20: transferFrom failed");
    }
}

library FixedPointMathLib {
    function mulDivDown(uint256 x, uint256 y, uint256 d) internal pure returns (uint256) {
        return (x * y) / d;
    }
    function mulDivUp(uint256 x, uint256 y, uint256 d) internal pure returns (uint256) {
        uint256 p = x * y;
        return p == 0 ? 0 : (p - 1) / d + 1;
    }
}

library Math {
    function min(uint256 a, uint256 b) internal pure returns (uint256) {
        return a < b ? a : b;
    }
    function saturatingSub(uint256 a, uint256 b) internal pure returns (uint256) {
        return a > b ? a - b : 0;
    }
}

library SafeCast {
    function toUint128(uint256 v) internal pure returns (uint128) {
        require(v <= type(uint128).max, "overflow u128");
        return uint128(v);
    }
    function toUint96(uint256 v) internal pure returns (uint96) {
        require(v <= type(uint96).max, "overflow u96");
        return uint96(v);
    }
}

library NestVaultAccountingLogic {}

contract AuthUpgradeable {
    address public owner;
    bool private _initialized;
    bool private _initializing;

    modifier initializer() {
        require(!_initialized || _initializing, "already initialized");
        bool wasInitializing = _initializing;
        if (!_initialized) {
            _initialized = true;
            _initializing = true;
        }
        _;
        if (!wasInitializing) {
            _initializing = false;
        }
    }

    modifier requiresAuth() {
        _;
    }

    function _disableInitializers() internal {
        _initialized = true;
        _initializing = false;
    }

    function __Auth_init(address _owner, address) internal onlyInitializing {
        owner = _owner;
    }

    modifier onlyInitializing() {
        require(_initializing, "not initializing");
        _;
    }
}

@program_id("NestHubAccountantProgramId111111111111111111111")
contract NestHubAccountant is AuthUpgradeable {
    using FixedPointMathLib for uint256;
    using SafeCast for uint256;

    struct AccountantState {
        address payoutAddress;
        uint128 feesOwedInBase;
        uint128 totalSharesLastUpdate;
        uint96 exchangeRate;
        uint32 allowedExchangeRateChangeUpper;
        uint32 allowedExchangeRateChangeLower;
        uint64 lastUpdateTimestamp;
        bool isPaused;
        uint32 minimumUpdateDelayInSeconds;
        uint32 managementFee;
        uint96 lastGrossRate;
    }

    struct PerformanceFeeCheckpoint {
        uint96 highWaterMark;
        uint96 clawbackReferenceRate;
        uint64 hwmLastUpdateTimestamp;
    }

    struct PerformanceFeeConfig {
        uint32 performanceFee;
        uint32 hurdleRate;
        uint32 holdbackRate;
        uint32 crystallizationWindow;
        uint32 epochsPerWindow;
    }

    struct RateProviderData {
        bool isPeggedToBase;
        IRateProvider rateProvider;
    }

    struct ReserveBatch {
        uint128 amount;
        uint64 timestamp;
    }

    struct PerformanceFeeReserve {
        mapping(uint256 => ReserveBatch) batches;
        uint64 batchHead;
        uint64 batchTail;
        uint128 totalReserve;
    }

    struct PerformanceFeeState {
        PerformanceFeeConfig config;
        PerformanceFeeCheckpoint checkpoint;
        PerformanceFeeReserve reserve;
    }

    struct NestAccountantStorage {
        AccountantState accountantState;
        mapping(ERC20 => RateProviderData) rateProviderData;
        uint256 totalPendingShares;
        PerformanceFeeState performanceFeeState;
    }

    enum FeeType {
        Management,
        Performance
    }

    @state
    NestAccountantStorage private store;

    ERC20 public base;
    uint8 public baseDecimals;
    address internal SHARE;

    uint256 internal constant DENOMINATOR = 1e6;
    uint256 internal constant MANAGEMENT_FEE_CAP = 0.2e6;
    uint256 internal constant PERFORMANCE_FEE_CAP = 0.5e6;
    uint256 internal constant HURDLE_RATE_CAP = 0.3e6;
    uint256 internal constant CRYSTALLIZATION_WINDOW_CAP = 365 days;
    uint256 internal constant EPOCHS_PER_WINDOW_CAP = 52;
    uint256 internal constant ONE_YEAR = 365 days;
    uint256 internal constant UPDATE_DELAY_CAP = 14 days;

    event FeesClaimed(address indexed feeAsset, uint256 amount);
    event FeeAccrued(uint8 indexed feeType, uint256 amount);
    event TotalPendingSharesUpdated(uint256 oldPendingShares, uint256 newPendingShares);
    event Paused();
    event Unpaused();
    event DelayInSecondsUpdated(uint32 oldDelay, uint32 newDelay);
    event UpperBoundUpdated(uint32 oldBound, uint32 newBound);
    event LowerBoundUpdated(uint32 oldBound, uint32 newBound);
    event ManagementFeeUpdated(uint32 oldFee, uint32 newFee);
    event PerformanceFeeUpdated(uint32 oldFee, uint32 newFee);
    event HighWaterMarkUpdated(uint96 oldHWM, uint96 newHWM);
    event HurdleRateUpdated(uint32 oldRate, uint32 newRate);
    event HoldbackRateUpdated(uint32 oldRate, uint32 newRate);
    event CrystallizationWindowUpdated(uint32 oldWindow, uint32 newWindow);
    event EpochsPerWindowUpdated(uint32 oldEpochs, uint32 newEpochs);
    event PayoutAddressUpdated(address oldPayout, address newPayout);
    event RateProviderUpdated(address asset, bool isPegged, address rateProvider);
    event ExchangeRateUpdated(uint96 oldRate, uint96 newRate, uint64 currentTime);

    constructor(address _base, address _share) {
        if (_base == address(0) || _share == address(0)) revert Errors.ZeroAddress();
        base = ERC20(_base);
        baseDecimals = ERC20(_base).decimals();
        SHARE = _share;
        _disableInitializers();
    }

    function initialize(
        uint256 _totalSharesLastUpdate,
        address _payoutAddress,
        uint96 _startingExchangeRate,
        uint32 _allowedExchangeRateChangeUpper,
        uint32 _allowedExchangeRateChangeLower,
        uint32 _minimumUpdateDelayInSeconds,
        uint32 _managementFee,
        uint32 _performanceFee,
        uint32 _hurdleRate,
        uint32 _holdbackRate,
        uint32 _crystallizationWindow,
        uint32 _epochsPerWindow,
        address _owner
    ) external virtual initializer {
        if (_startingExchangeRate == 0) revert Errors.InvalidRate();
        if (_owner == address(0)) revert Errors.ZeroAddress();

        store.accountantState.lastUpdateTimestamp = uint64(block.timestamp);
        store.accountantState.totalSharesLastUpdate = _totalSharesLastUpdate.toUint128();
        store.accountantState.exchangeRate = _startingExchangeRate;
        store.accountantState.lastGrossRate = _startingExchangeRate;
        store.performanceFeeState.checkpoint.highWaterMark = _startingExchangeRate;
        store.performanceFeeState.checkpoint.hwmLastUpdateTimestamp = uint64(block.timestamp);
        store.performanceFeeState.checkpoint.clawbackReferenceRate = _startingExchangeRate;

        _setPayoutAddress(_payoutAddress);
        _setAllowedExchangeRateChangeUpper(_allowedExchangeRateChangeUpper);
        _setAllowedExchangeRateChangeLower(_allowedExchangeRateChangeLower);
        _setMinimumUpdateDelayInSeconds(_minimumUpdateDelayInSeconds);

        _setManagementFee(_managementFee);
        _setPerformanceFee(_performanceFee);
        _setHurdleRate(_hurdleRate);
        _setHoldbackRate(_holdbackRate);
        _setCrystallizationWindow(_crystallizationWindow);
        _setEpochsPerWindow(_epochsPerWindow);

        __Auth_init(_owner, address(0));
    }

    function version() public pure returns (string memory) {
        return "1.0.0";
    }

    function updateExchangeRate(uint96 _newExchangeRate, uint128 _totalShareSupply) external requiresAuth {
        uint64 _currentTime = uint64(block.timestamp);
        uint256 _currentExchangeRate = store.accountantState.exchangeRate;
        uint256 _totalShares = uint256(_totalShareSupply);
        if (_totalShareSupply < IERC20(SHARE).totalSupply()) revert Errors.TotalSupplyBelowLocal();
        uint256 _oneShare = 10 ** uint256(ERC20(SHARE).decimals());

        if (_currentTime < store.accountantState.lastUpdateTimestamp + store.accountantState.minimumUpdateDelayInSeconds) {
            revert Errors.MinimumUpdateDelayNotPassed();
        }

        _crystallizeMaturedBatches();

        uint256 _postManagementFeeRate = _accrueManagementFees(_newExchangeRate, _totalShares, _oneShare);

        uint256 _postFeeRate =
            _accruePerformanceFees(_newExchangeRate, _postManagementFeeRate, _totalShares, _oneShare, _currentTime);

        if (
            _postFeeRate > _currentExchangeRate.mulDivDown(store.accountantState.allowedExchangeRateChangeUpper, DENOMINATOR)
                || _postFeeRate < _currentExchangeRate.mulDivDown(store.accountantState.allowedExchangeRateChangeLower, DENOMINATOR)
        ) {
            revert Errors.RateOutOfBounds();
        }

        store.accountantState.lastUpdateTimestamp = _currentTime;
        store.accountantState.totalSharesLastUpdate = _totalShares.toUint128();
        store.accountantState.lastGrossRate = uint96(_newExchangeRate);
        store.accountantState.exchangeRate = _postFeeRate.toUint96();

        emit ExchangeRateUpdated(uint96(_currentExchangeRate), _postFeeRate.toUint96(), _currentTime);
    }

    function claimFees(ERC20 _feeAsset) external {
        if (msg.sender != SHARE) revert Errors.OnlyCallableByNestShare();

        if (store.accountantState.isPaused) revert Errors.Paused();

        _crystallizeMaturedBatches();

        if (store.accountantState.feesOwedInBase == 0) revert Errors.ZeroFeesOwed();

        uint256 _feesOwedInFeeAsset;
        uint256 _remainder;
        if (address(_feeAsset) == address(base)) {
            _feesOwedInFeeAsset = store.accountantState.feesOwedInBase;
        } else {
            RateProviderData memory _data = store.rateProviderData[_feeAsset];
            uint8 _feeAssetDecimals = ERC20(_feeAsset).decimals();
            (uint256 _feesOwedInBaseUsingFeeAssetDecimals, uint256 remainder_) =
                _changeDecimals(store.accountantState.feesOwedInBase, baseDecimals, _feeAssetDecimals);
            _remainder = remainder_;
            if (_data.isPeggedToBase) {
                _feesOwedInFeeAsset = _feesOwedInBaseUsingFeeAssetDecimals;
            } else {
                uint256 _rate = _data.rateProvider.getRate();
                _feesOwedInFeeAsset = _feesOwedInBaseUsingFeeAssetDecimals.mulDivDown(10 ** uint256(_feeAssetDecimals), _rate);
            }
        }

        store.accountantState.feesOwedInBase = _remainder.toUint128();
        SafeERC20.safeTransferFrom(IERC20(address(_feeAsset)), SHARE, store.accountantState.payoutAddress, _feesOwedInFeeAsset);

        emit FeesClaimed(address(_feeAsset), _feesOwedInFeeAsset);
    }

    function pause() external requiresAuth {
        store.accountantState.isPaused = true;
        emit Paused();
    }

    function unpause() external requiresAuth {
        store.accountantState.isPaused = false;
        emit Unpaused();
    }

    function updateDelay(uint32 _minimumUpdateDelayInSeconds) external requiresAuth {
        uint32 _oldDelay = store.accountantState.minimumUpdateDelayInSeconds;
        _setMinimumUpdateDelayInSeconds(_minimumUpdateDelayInSeconds);
        emit DelayInSecondsUpdated(_oldDelay, _minimumUpdateDelayInSeconds);
    }

    function updateUpper(uint32 _allowedExchangeRateChangeUpper) external requiresAuth {
        uint32 _oldBound = store.accountantState.allowedExchangeRateChangeUpper;
        _setAllowedExchangeRateChangeUpper(_allowedExchangeRateChangeUpper);
        emit UpperBoundUpdated(_oldBound, _allowedExchangeRateChangeUpper);
    }

    function updateLower(uint32 _allowedExchangeRateChangeLower) external requiresAuth {
        uint32 _oldBound = store.accountantState.allowedExchangeRateChangeLower;
        _setAllowedExchangeRateChangeLower(_allowedExchangeRateChangeLower);
        emit LowerBoundUpdated(_oldBound, _allowedExchangeRateChangeLower);
    }

    function updateManagementFee(uint32 _managementFee, uint128 _totalShareSupply) external virtual requiresAuth {
        uint32 _oldFee = store.accountantState.managementFee;

        uint64 _currentTime = uint64(block.timestamp);
        uint256 _timeDelta = _currentTime - store.accountantState.lastUpdateTimestamp;
        if (_timeDelta > 0) {
            uint256 _totalShares = uint256(_totalShareSupply);
            if (_totalShareSupply < IERC20(SHARE).totalSupply()) revert Errors.TotalSupplyBelowLocal();

            if (_oldFee > 0) {
                uint256 _oneShare = 10 ** uint256(ERC20(SHARE).decimals());
                uint256 _rateBasis = uint256(store.accountantState.lastGrossRate);
                uint256 _mgmtDiscount = _annualize(_rateBasis * uint256(_oldFee), _timeDelta);
                if (_totalShares > 0) {
                    uint256 _shareSupplyBasis = Math.min(uint256(store.accountantState.totalSharesLastUpdate), _totalShares);
                    uint256 _mgmtFeeBase = _mgmtDiscount.mulDivDown(_shareSupplyBasis, _oneShare);
                    if (_mgmtFeeBase > 0) {
                        store.accountantState.feesOwedInBase = (uint256(store.accountantState.feesOwedInBase) + _mgmtFeeBase).toUint128();
                        emit FeeAccrued(uint8(FeeType.Management), _mgmtFeeBase);
                    }
                }
            }

            store.accountantState.lastUpdateTimestamp = _currentTime;
            store.accountantState.totalSharesLastUpdate = _totalShares.toUint128();
        }

        _setManagementFee(_managementFee);
        emit ManagementFeeUpdated(_oldFee, _managementFee);
    }

    function updatePerformanceFee(uint32 _performanceFee) external requiresAuth {
        uint32 _oldFee = store.performanceFeeState.config.performanceFee;
        _setPerformanceFee(_performanceFee);
        if (_oldFee == 0 && _performanceFee > 0) {
            if (store.accountantState.lastGrossRate == 0) revert Errors.InvalidRate();
            store.performanceFeeState.checkpoint.highWaterMark = store.accountantState.lastGrossRate;
            store.performanceFeeState.checkpoint.hwmLastUpdateTimestamp = uint64(block.timestamp);
            if (store.performanceFeeState.reserve.totalReserve == 0) {
                store.performanceFeeState.checkpoint.clawbackReferenceRate = store.accountantState.lastGrossRate;
            }
        }
        emit PerformanceFeeUpdated(_oldFee, _performanceFee);
    }

    function resetHighWaterMark(uint96 _newHighWaterMark) external requiresAuth {
        if (_newHighWaterMark == 0) revert Errors.InvalidRate();
        uint96 _oldHWM = store.performanceFeeState.checkpoint.highWaterMark;
        store.performanceFeeState.checkpoint.highWaterMark = _newHighWaterMark;
        store.performanceFeeState.checkpoint.hwmLastUpdateTimestamp = uint64(block.timestamp);
        store.performanceFeeState.checkpoint.clawbackReferenceRate = _newHighWaterMark;
        emit HighWaterMarkUpdated(_oldHWM, _newHighWaterMark);
    }

    function updateHurdleRate(uint32 _hurdleRate) external requiresAuth {
        uint32 _oldRate = store.performanceFeeState.config.hurdleRate;
        if (_oldRate == _hurdleRate) revert Errors.SameValue();
        uint64 _currentTime = uint64(block.timestamp);

        if (_oldRate > 0) {
            uint256 _timeDelta = _currentTime - store.performanceFeeState.checkpoint.hwmLastUpdateTimestamp;
            if (_timeDelta > 0) {
                uint256 _hwm = uint256(store.performanceFeeState.checkpoint.highWaterMark);
                store.performanceFeeState.checkpoint.highWaterMark = (_hwm + _annualize(_oldRate * _hwm, _timeDelta)).toUint96();
            }
        }

        store.performanceFeeState.checkpoint.hwmLastUpdateTimestamp = _currentTime;

        _setHurdleRate(_hurdleRate);
        emit HurdleRateUpdated(_oldRate, _hurdleRate);
    }

    function updateHoldbackRate(uint32 _holdbackRate) external requiresAuth {
        uint32 _oldRate = store.performanceFeeState.config.holdbackRate;
        _setHoldbackRate(_holdbackRate);
        emit HoldbackRateUpdated(_oldRate, _holdbackRate);
    }

    function updateCrystallizationWindow(uint32 _crystallizationWindow) external requiresAuth {
        uint32 _oldWindow = store.performanceFeeState.config.crystallizationWindow;
        _setCrystallizationWindow(_crystallizationWindow);
        if (_crystallizationWindow == 0 && _oldWindow > 0) _crystallizeMaturedBatches();
        emit CrystallizationWindowUpdated(_oldWindow, _crystallizationWindow);
    }

    function updateEpochsPerWindow(uint32 _epochsPerWindow) external requiresAuth {
        uint32 _oldEpochs = store.performanceFeeState.config.epochsPerWindow;
        _setEpochsPerWindow(_epochsPerWindow);
        emit EpochsPerWindowUpdated(_oldEpochs, _epochsPerWindow);
    }

    function updatePayoutAddress(address _payoutAddress) external requiresAuth {
        address _oldPayout = store.accountantState.payoutAddress;
        _setPayoutAddress(_payoutAddress);
        emit PayoutAddressUpdated(_oldPayout, _payoutAddress);
    }

    function setRateProviderData(ERC20 asset, bool isPeggedToBase, address rateProvider) external requiresAuth {
        if (!isPeggedToBase && rateProvider == address(0)) revert Errors.ZeroAddress();
        store.rateProviderData[asset] =
            RateProviderData({isPeggedToBase: isPeggedToBase, rateProvider: IRateProvider(rateProvider)});
        emit RateProviderUpdated(address(asset), isPeggedToBase, rateProvider);
    }

    function getRate() public view returns (uint256 rate) {
        rate = store.accountantState.exchangeRate;
    }

    function getRateSafe() external view returns (uint256 rate) {
        if (store.accountantState.isPaused) revert Errors.Paused();
        rate = store.accountantState.exchangeRate;
    }

    function getRateInQuote(ERC20 _quote) public view returns (uint256 _rateInQuote) {
        if (address(_quote) == address(base)) {
            _rateInQuote = store.accountantState.exchangeRate;
        } else {
            RateProviderData memory _data = store.rateProviderData[_quote];
            uint8 _quoteDecimals = ERC20(_quote).decimals();
            (uint256 _exchangeRateInQuoteDecimals,) =
                _changeDecimals(store.accountantState.exchangeRate, baseDecimals, _quoteDecimals);
            if (_data.isPeggedToBase) {
                _rateInQuote = _exchangeRateInQuoteDecimals;
            } else {
                uint256 _quoteRate = _data.rateProvider.getRate();
                uint256 _oneQuote = 10 ** uint256(_quoteDecimals);
                _rateInQuote = _oneQuote.mulDivDown(_exchangeRateInQuoteDecimals, _quoteRate);
            }
        }
    }

    function getRateInQuoteSafe(ERC20 _quote) public view returns (uint256 _rateInQuote) {
        if (store.accountantState.isPaused) revert Errors.Paused();
        _rateInQuote = getRateInQuote(_quote);
    }

    function getAccountantState() public view virtual returns (AccountantState memory) {
        return store.accountantState;
    }

    function share() external view returns (address) {
        return SHARE;
    }

    function getPerformanceFeeConfig() public view returns (PerformanceFeeConfig memory) {
        return store.performanceFeeState.config;
    }

    function getPerformanceFeeCheckpoint() public view returns (PerformanceFeeCheckpoint memory) {
        return store.performanceFeeState.checkpoint;
    }

    function getPerformanceFeeReserve()
        public
        view
        returns (uint128 totalReserve_, uint64 batchHead_, uint64 batchTail_)
    {
        totalReserve_ = store.performanceFeeState.reserve.totalReserve;
        batchHead_ = store.performanceFeeState.reserve.batchHead;
        batchTail_ = store.performanceFeeState.reserve.batchTail;
    }

    function totalPendingShares() external view returns (uint256) {
        return store.totalPendingShares;
    }

    function increaseTotalPendingShares(uint256 _amount) external requiresAuth {
        uint256 _oldPendingShares = store.totalPendingShares;
        store.totalPendingShares = _oldPendingShares + _amount;
        emit TotalPendingSharesUpdated(_oldPendingShares, store.totalPendingShares);
    }

    function decreaseTotalPendingShares(uint256 _amount) external requiresAuth {
        uint256 _oldPendingShares = store.totalPendingShares;
        if (_amount > _oldPendingShares) revert Errors.InsufficientBalance();
        store.totalPendingShares = _oldPendingShares - _amount;
        emit TotalPendingSharesUpdated(_oldPendingShares, store.totalPendingShares);
    }

    function _accrueManagementFees(uint256 _newExchangeRate, uint256 _totalShares, uint256 _oneShare)
        internal
        returns (uint256 _postManagementFeeRate)
    {
        _postManagementFeeRate = _newExchangeRate;

        if (_totalShares > 0) {
            uint256 _rateBasis = Math.min(uint256(store.accountantState.lastGrossRate), _newExchangeRate);
            uint256 _mgmtDiscount =
                _annualize(_rateBasis * uint256(store.accountantState.managementFee), block.timestamp - store.accountantState.lastUpdateTimestamp);
            uint256 _shareSupplyBasis = Math.min(uint256(store.accountantState.totalSharesLastUpdate), _totalShares);
            uint256 _rateHaircut = _mgmtDiscount.mulDivDown(_shareSupplyBasis, _totalShares);
            _postManagementFeeRate = Math.saturatingSub(_newExchangeRate, _rateHaircut);
            uint256 _mgmtFeeBase = _rateHaircut.mulDivDown(_totalShares, _oneShare);

            if (_mgmtFeeBase > 0) {
                store.accountantState.feesOwedInBase = (uint256(store.accountantState.feesOwedInBase) + _mgmtFeeBase).toUint128();
                emit FeeAccrued(uint8(FeeType.Management), _mgmtFeeBase);
            }
        }
    }

    function _accruePerformanceFees(
        uint256 _newExchangeRate,
        uint256 _postManagementFeeRate,
        uint256 _totalShares,
        uint256 _oneShare,
        uint64 _currentTime
    ) internal returns (uint256 _postFeeRate) {
        uint256 _hwm = uint256(store.performanceFeeState.checkpoint.highWaterMark);
        uint256 _totalReserve = uint256(store.performanceFeeState.reserve.totalReserve);
        _postFeeRate = _postManagementFeeRate;

        uint256 _postHurdleHWM =
            _hwm + _annualize(uint256(store.performanceFeeState.config.hurdleRate) * _hwm, _currentTime - store.performanceFeeState.checkpoint.hwmLastUpdateTimestamp);

        if (store.performanceFeeState.config.performanceFee == 0 || _newExchangeRate <= _postHurdleHWM) {
            uint256 _clawbackRef = uint256(store.performanceFeeState.checkpoint.clawbackReferenceRate);

            if (_newExchangeRate >= _hwm && _clawbackRef < _postFeeRate) {
                store.performanceFeeState.checkpoint.clawbackReferenceRate = _postFeeRate.toUint96();
                return _postFeeRate;
            }

            if (_newExchangeRate < _clawbackRef && _totalReserve > 0 && _totalShares > 0) {
                uint256 _shortfallBase = (_clawbackRef - _newExchangeRate).mulDivDown(_totalShares, _oneShare);
                uint256 _clawback = Math.min(_shortfallBase, _totalReserve);
                uint256 _clawbackRate = _clawback.mulDivDown(_oneShare, _totalShares);
                if (_clawbackRate > 0) {
                    _clawbackReserve(_clawbackRate.mulDivUp(_totalShares, _oneShare));
                    _postFeeRate += _clawbackRate;
                    store.performanceFeeState.checkpoint.clawbackReferenceRate = _newExchangeRate.toUint96();
                }
            }
            return _postFeeRate;
        }

        uint256 _gain = _newExchangeRate - _postHurdleHWM;
        uint256 _gainBase = _gain.mulDivDown(_totalShares, _oneShare);
        uint256 _perfFeeBase = _gainBase.mulDivDown(store.performanceFeeState.config.performanceFee, DENOMINATOR);

        store.performanceFeeState.checkpoint.highWaterMark = _newExchangeRate.toUint96();
        store.performanceFeeState.checkpoint.hwmLastUpdateTimestamp = _currentTime;
        store.performanceFeeState.checkpoint.clawbackReferenceRate = _postFeeRate.toUint96();

        if (_perfFeeBase == 0 || _totalShares == 0) return _postFeeRate;

        uint256 _perfFeePerShare = _perfFeeBase.mulDivDown(_oneShare, _totalShares);
        _postFeeRate = Math.saturatingSub(_postManagementFeeRate, _perfFeePerShare);

        store.performanceFeeState.checkpoint.clawbackReferenceRate = _postFeeRate.toUint96();

        if (store.performanceFeeState.config.holdbackRate > 0 && store.performanceFeeState.config.crystallizationWindow > 0) {
            uint256 _holdbackBase = _perfFeeBase.mulDivDown(store.performanceFeeState.config.holdbackRate, DENOMINATOR);
            uint256 _credited = _perfFeeBase - _holdbackBase;
            if (_credited > 0) {
                store.accountantState.feesOwedInBase = (uint256(store.accountantState.feesOwedInBase) + _credited).toUint128();
                emit FeeAccrued(uint8(FeeType.Performance), _credited);
            }
            _holdbackReserve(_holdbackBase, _currentTime);
        } else if (_perfFeeBase > 0) {
            store.accountantState.feesOwedInBase = (uint256(store.accountantState.feesOwedInBase) + _perfFeeBase).toUint128();
            emit FeeAccrued(uint8(FeeType.Performance), _perfFeeBase);
        }
    }

    function _annualize(uint256 _value, uint256 _timeElapsed) internal pure returns (uint256) {
        return _value.mulDivDown(_timeElapsed, DENOMINATOR * ONE_YEAR);
    }

    function _crystallizeMaturedBatches() internal {
        uint32 _window = store.performanceFeeState.config.crystallizationWindow;

        if (store.performanceFeeState.reserve.batchHead == store.performanceFeeState.reserve.batchTail) return;

        uint64 _head = store.performanceFeeState.reserve.batchHead;
        uint64 _tail = store.performanceFeeState.reserve.batchTail;
        uint256 _crystallized = 0;
        uint64 _startHead = _head;

        while (_head < _tail) {
            ReserveBatch storage _batch = store.performanceFeeState.reserve.batches[_head];
            if (_window > 0 && uint256(_batch.timestamp) + uint256(_window) > block.timestamp) break;
            _crystallized += _batch.amount;
            delete store.performanceFeeState.reserve.batches[_head];
            _head++;
        }

        if (_head != _startHead) store.performanceFeeState.reserve.batchHead = _head;

        if (_crystallized > 0) {
            store.performanceFeeState.reserve.totalReserve -= _crystallized.toUint128();
            store.accountantState.feesOwedInBase = (uint256(store.accountantState.feesOwedInBase) + _crystallized).toUint128();
            emit FeeAccrued(uint8(FeeType.Performance), _crystallized);
        }
    }

    function _holdbackReserve(uint256 _amount, uint64 _currentTime) internal {
        if (_amount == 0) return;

        uint256 _epochDuration = _getEpochDuration();
        uint64 _tail = store.performanceFeeState.reserve.batchTail;

        if (_tail > store.performanceFeeState.reserve.batchHead) {
            ReserveBatch storage _lastBatch = store.performanceFeeState.reserve.batches[_tail - 1];
            if (_epochDuration > 0 && _currentTime / _epochDuration == _lastBatch.timestamp / _epochDuration) {
                _lastBatch.amount += _amount.toUint128();
                _lastBatch.timestamp = _currentTime;
                store.performanceFeeState.reserve.totalReserve += _amount.toUint128();
                return;
            }
        }

        store.performanceFeeState.reserve.batches[_tail].amount = _amount.toUint128();
        store.performanceFeeState.reserve.batches[_tail].timestamp = _currentTime;
        store.performanceFeeState.reserve.batchTail = _tail + 1;
        store.performanceFeeState.reserve.totalReserve += _amount.toUint128();
    }

    function _clawbackReserve(uint256 _amount) internal {
        uint64 _tail = store.performanceFeeState.reserve.batchTail;
        uint64 _head = store.performanceFeeState.reserve.batchHead;
        uint256 _remaining = _amount;

        while (_remaining > 0 && _tail > _head) {
            _tail--;
            ReserveBatch storage _batch = store.performanceFeeState.reserve.batches[_tail];
            if (_batch.amount <= _remaining) {
                _remaining -= _batch.amount;
                delete store.performanceFeeState.reserve.batches[_tail];
            } else {
                _batch.amount -= uint128(_remaining);
                _remaining = 0;
                _tail++;
            }
        }

        store.performanceFeeState.reserve.batchTail = _tail;
        store.performanceFeeState.reserve.totalReserve -= _amount.toUint128();
    }

    function _getEpochDuration() internal view returns (uint256) {
        if (store.performanceFeeState.config.crystallizationWindow == 0 || store.performanceFeeState.config.epochsPerWindow == 0) return 0;
        uint256 _duration = uint256(store.performanceFeeState.config.crystallizationWindow) / uint256(store.performanceFeeState.config.epochsPerWindow);
        return _duration > 1 days ? _duration : 1 days;
    }

    function _setMinimumUpdateDelayInSeconds(uint32 _minimumUpdateDelayInSeconds) internal {
        if (_minimumUpdateDelayInSeconds > UPDATE_DELAY_CAP) revert Errors.UpdateDelayTooLarge();
        store.accountantState.minimumUpdateDelayInSeconds = _minimumUpdateDelayInSeconds;
    }

    function _setAllowedExchangeRateChangeUpper(uint32 _allowedExchangeRateChangeUpper) internal {
        if (_allowedExchangeRateChangeUpper < DENOMINATOR) revert Errors.UpperBoundTooSmall();
        store.accountantState.allowedExchangeRateChangeUpper = _allowedExchangeRateChangeUpper;
    }

    function _setAllowedExchangeRateChangeLower(uint32 _allowedExchangeRateChangeLower) internal {
        if (_allowedExchangeRateChangeLower > DENOMINATOR) revert Errors.LowerBoundTooLarge();
        store.accountantState.allowedExchangeRateChangeLower = _allowedExchangeRateChangeLower;
    }

    function _setManagementFee(uint32 _managementFee) internal {
        if (_managementFee > MANAGEMENT_FEE_CAP) revert Errors.ManagementFeeTooLarge();
        store.accountantState.managementFee = _managementFee;
    }

    function _setPerformanceFee(uint32 _performanceFee) internal {
        if (_performanceFee > PERFORMANCE_FEE_CAP) revert Errors.PerformanceFeeTooLarge();
        store.performanceFeeState.config.performanceFee = _performanceFee;
    }

    function _setHurdleRate(uint32 _hurdleRate) internal {
        if (_hurdleRate > HURDLE_RATE_CAP) revert Errors.HurdleRateTooLarge();
        store.performanceFeeState.config.hurdleRate = _hurdleRate;
    }

    function _setHoldbackRate(uint32 _holdbackRate) internal {
        if (_holdbackRate > DENOMINATOR) revert Errors.HoldbackRateTooLarge();
        store.performanceFeeState.config.holdbackRate = _holdbackRate;
    }

    function _setCrystallizationWindow(uint32 _crystallizationWindow) internal {
        if (_crystallizationWindow > CRYSTALLIZATION_WINDOW_CAP) revert Errors.CrystallizationWindowTooLarge();
        store.performanceFeeState.config.crystallizationWindow = _crystallizationWindow;
    }

    function _setEpochsPerWindow(uint32 _epochsPerWindow) internal {
        if (_epochsPerWindow > EPOCHS_PER_WINDOW_CAP) revert Errors.EpochsPerWindowTooLarge();
        store.performanceFeeState.config.epochsPerWindow = _epochsPerWindow;
    }

    function _setPayoutAddress(address _payoutAddress) internal {
        if (_payoutAddress == address(0)) revert Errors.ZeroAddress();
        store.accountantState.payoutAddress = _payoutAddress;
    }

    function _changeDecimals(uint256 _amount, uint8 _fromDecimals, uint8 _toDecimals)
        internal
        pure
        returns (uint256 _amountAdjusted, uint256 _remainder)
    {
        if (_fromDecimals == _toDecimals) {
            _amountAdjusted = _amount;
        } else if (_fromDecimals < _toDecimals) {
            _amountAdjusted = _amount * 10 ** uint256(_toDecimals - _fromDecimals);
        } else {
            _amountAdjusted = _amount / 10 ** uint256(_fromDecimals - _toDecimals);
            _remainder = _amount % 10 ** uint256(_fromDecimals - _toDecimals);
        }
    }
}