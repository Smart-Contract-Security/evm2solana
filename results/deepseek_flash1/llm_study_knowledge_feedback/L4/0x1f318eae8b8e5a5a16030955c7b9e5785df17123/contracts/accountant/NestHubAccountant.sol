// SPDX-License-Identifier: AGPL-3.0-only

import {AccountInfo} from "solana";

contract NestHubAccountant {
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
        address rateProvider;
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
        mapping(address => RateProviderData) rateProviderData;
        uint256 totalPendingShares;
        PerformanceFeeState performanceFeeState;
    }

    enum FeeType {
        Management,
        Performance
    }

    address public immutable base;
    uint8 public immutable baseDecimals;
    address internal immutable SHARE;

    uint256 internal constant DENOMINATOR = 1e6;
    uint256 internal constant MANAGEMENT_FEE_CAP = 0.2e6;
    uint256 internal constant PERFORMANCE_FEE_CAP = 0.5e6;
    uint256 internal constant HURDLE_RATE_CAP = 0.3e6;
    uint256 internal constant CRYSTALLIZATION_WINDOW_CAP = 365 days;
    uint256 internal constant EPOCHS_PER_WINDOW_CAP = 52;
    uint256 internal constant ONE_YEAR = 365 days;
    uint256 internal constant UPDATE_DELAY_CAP = 14 days;

    bytes32 private constant NestAccountantStorageLocation =
        0xb378036f9633fc394c3579301b38ac88997c2589544525e367cd650f76eaa300;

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

    address private _owner;
    bool private _initialized;

    constructor(address _base, address _share) {
        if (_base == address(0) || _share == address(0)) revert("ZeroAddress");
        base = _base;
        baseDecimals = 9;
        SHARE = _share;
        _initialized = true;
    }

    function _getNestAccountantStorage() private pure returns (NestAccountantStorage storage $) {
        assembly {
            $.slot := NestAccountantStorageLocation
        }
    }

    modifier requiresAuth() {
        if (tx.accounts.signer.key != _owner) revert("Unauthorized");
        _;
    }

    modifier initializer() {
        if (_initialized) revert("AlreadyInitialized");
        _;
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
        if (_startingExchangeRate == 0) revert("InvalidRate");
        if (_owner == address(0)) revert("ZeroAddress");

        NestAccountantStorage storage $ = _getNestAccountantStorage();
        AccountantState storage state = $.accountantState;
        PerformanceFeeCheckpoint storage checkpoint = $.performanceFeeState.checkpoint;
        state.lastUpdateTimestamp = uint64(block.timestamp);
        state.totalSharesLastUpdate = SafeCast.toUint128(_totalSharesLastUpdate);
        state.exchangeRate = _startingExchangeRate;
        state.lastGrossRate = _startingExchangeRate;
        checkpoint.highWaterMark = _startingExchangeRate;
        checkpoint.hwmLastUpdateTimestamp = uint64(block.timestamp);
        checkpoint.clawbackReferenceRate = _startingExchangeRate;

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

        _owner = _owner;
        _initialized = true;
    }

    function version() public pure returns (string memory) {
        return "1.0.0";
    }

    function updateExchangeRate(uint96 _newExchangeRate, uint128 _totalShareSupply) external requiresAuth {
        NestAccountantStorage storage $ = _getNestAccountantStorage();
        AccountantState storage state = $.accountantState;
        uint64 _currentTime = uint64(block.timestamp);
        uint256 _currentExchangeRate = state.exchangeRate;
        uint256 _totalShares = uint256(_totalShareSupply);
        if (_totalShareSupply < 0) revert("TotalSupplyBelowLocal");
        uint256 _oneShare = 10 ** 9;

        if (_currentTime < state.lastUpdateTimestamp + state.minimumUpdateDelayInSeconds) {
            revert("MinimumUpdateDelayNotPassed");
        }

        _crystallizeMaturedBatches();

        uint256 _postManagementFeeRate = _accrueManagementFees(_newExchangeRate, _totalShares, _oneShare);

        uint256 _postFeeRate =
            _accruePerformanceFees(_newExchangeRate, _postManagementFeeRate, _totalShares, _oneShare, _currentTime);

        if (
            _postFeeRate > _currentExchangeRate.mulDivDown(state.allowedExchangeRateChangeUpper, DENOMINATOR)
                || _postFeeRate < _currentExchangeRate.mulDivDown(state.allowedExchangeRateChangeLower, DENOMINATOR)
        ) {
            revert("RateOutOfBounds");
        }

        state.lastUpdateTimestamp = _currentTime;
        state.totalSharesLastUpdate = SafeCast.toUint128(_totalShares);
        state.lastGrossRate = uint96(_newExchangeRate);
        state.exchangeRate = SafeCast.toUint96(_postFeeRate);

        emit ExchangeRateUpdated(uint96(_currentExchangeRate), SafeCast.toUint96(_postFeeRate), _currentTime);
    }

    function claimFees(address _feeAsset) external {
        if (tx.accounts.signer.key != SHARE) revert("OnlyCallableByNestShare");

        NestAccountantStorage storage $ = _getNestAccountantStorage();
        AccountantState storage state = $.accountantState;

        if (state.isPaused) revert("Paused");

        _crystallizeMaturedBatches();

        if (state.feesOwedInBase == 0) revert("ZeroFeesOwed");

        uint256 _feesOwedInFeeAsset;
        uint256 _remainder;
        if (_feeAsset == base) {
            _feesOwedInFeeAsset = state.feesOwedInBase;
        } else {
            RateProviderData memory _data = $.rateProviderData[_feeAsset];
            uint8 _feeAssetDecimals = 9;
            (uint256 _feesOwedInBaseUsingFeeAssetDecimals, uint256 remainder_) =
                _changeDecimals(state.feesOwedInBase, baseDecimals, _feeAssetDecimals);
            _remainder = remainder_;
            if (_data.isPeggedToBase) {
                _feesOwedInFeeAsset = _feesOwedInBaseUsingFeeAssetDecimals;
            } else {
                uint256 _rate = _getRate(_data.rateProvider);
                _feesOwedInFeeAsset = _feesOwedInBaseUsingFeeAssetDecimals.mulDivDown(10 ** _feeAssetDecimals, _rate);
            }
        }

        state.feesOwedInBase = SafeCast.toUint128(_remainder);
        _transferFrom(_feeAsset, SHARE, state.payoutAddress, _feesOwedInFeeAsset);

        emit FeesClaimed(_feeAsset, _feesOwedInFeeAsset);
    }

    function pause() external requiresAuth {
        _getNestAccountantStorage().accountantState.isPaused = true;
        emit Paused();
    }

    function unpause() external requiresAuth {
        _getNestAccountantStorage().accountantState.isPaused = false;
        emit Unpaused();
    }

    function updateDelay(uint32 _minimumUpdateDelayInSeconds) external requiresAuth {
        uint32 _oldDelay = _getNestAccountantStorage().accountantState.minimumUpdateDelayInSeconds;
        _setMinimumUpdateDelayInSeconds(_minimumUpdateDelayInSeconds);
        emit DelayInSecondsUpdated(_oldDelay, _minimumUpdateDelayInSeconds);
    }

    function updateUpper(uint32 _allowedExchangeRateChangeUpper) external requiresAuth {
        uint32 _oldBound = _getNestAccountantStorage().accountantState.allowedExchangeRateChangeUpper;
        _setAllowedExchangeRateChangeUpper(_allowedExchangeRateChangeUpper);
        emit UpperBoundUpdated(_oldBound, _allowedExchangeRateChangeUpper);
    }

    function updateLower(uint32 _allowedExchangeRateChangeLower) external requiresAuth {
        uint32 _oldBound = _getNestAccountantStorage().accountantState.allowedExchangeRateChangeLower;
        _setAllowedExchangeRateChangeLower(_allowedExchangeRateChangeLower);
        emit LowerBoundUpdated(_oldBound, _allowedExchangeRateChangeLower);
    }

    function updateManagementFee(uint32 _managementFee, uint128 _totalShareSupply) external virtual requiresAuth {
        NestAccountantStorage storage $ = _getNestAccountantStorage();
        AccountantState storage state = $.accountantState;
        uint32 _oldFee = state.managementFee;

        uint64 _currentTime = uint64(block.timestamp);
        uint256 _timeDelta = _currentTime - state.lastUpdateTimestamp;
        if (_timeDelta > 0) {
            uint256 _totalShares = uint256(_totalShareSupply);
            if (_totalShareSupply < 0) revert("TotalSupplyBelowLocal");

            if (_oldFee > 0) {
                uint256 _oneShare = 10 ** 9;
                uint256 _rateBasis = uint256(state.lastGrossRate);
                uint256 _mgmtDiscount = _annualize(_rateBasis * uint256(_oldFee), _timeDelta);
                if (_totalShares > 0) {
                    uint256 _shareSupplyBasis = Math.min(uint256(state.totalSharesLastUpdate), _totalShares);
                    uint256 _mgmtFeeBase = _mgmtDiscount.mulDivDown(_shareSupplyBasis, _oneShare);
                    if (_mgmtFeeBase > 0) {
                        state.feesOwedInBase = SafeCast.toUint128(uint256(state.feesOwedInBase) + _mgmtFeeBase);
                        emit FeeAccrued(uint8(FeeType.Management), _mgmtFeeBase);
                    }
                }
            }

            state.lastUpdateTimestamp = _currentTime;
            state.totalSharesLastUpdate = SafeCast.toUint128(_totalShares);
        }

        _setManagementFee(_managementFee);
        emit ManagementFeeUpdated(_oldFee, _managementFee);
    }

    function updatePerformanceFee(uint32 _performanceFee) external requiresAuth {
        NestAccountantStorage storage $ = _getNestAccountantStorage();
        PerformanceFeeConfig storage feeConfig = $.performanceFeeState.config;
        PerformanceFeeCheckpoint storage checkpoint = $.performanceFeeState.checkpoint;
        AccountantState storage state = $.accountantState;
        uint32 _oldFee = feeConfig.performanceFee;
        _setPerformanceFee(_performanceFee);
        if (_oldFee == 0 && _performanceFee > 0) {
            if (state.lastGrossRate == 0) revert("InvalidRate");
            checkpoint.highWaterMark = state.lastGrossRate;
            checkpoint.hwmLastUpdateTimestamp = uint64(block.timestamp);
            if ($.performanceFeeState.reserve.totalReserve == 0) {
                checkpoint.clawbackReferenceRate = state.lastGrossRate;
            }
        }
        emit PerformanceFeeUpdated(_oldFee, _performanceFee);
    }

    function resetHighWaterMark(uint96 _newHighWaterMark) external requiresAuth {
        if (_newHighWaterMark == 0) revert("InvalidRate");
        PerformanceFeeCheckpoint storage checkpoint = _getNestAccountantStorage().performanceFeeState.checkpoint;
        uint96 _oldHWM = checkpoint.highWaterMark;
        checkpoint.highWaterMark = _newHighWaterMark;
        checkpoint.hwmLastUpdateTimestamp = uint64(block.timestamp);
        checkpoint.clawbackReferenceRate = _newHighWaterMark;
        emit HighWaterMarkUpdated(_oldHWM, _newHighWaterMark);
    }

    function updateHurdleRate(uint32 _hurdleRate) external requiresAuth {
        NestAccountantStorage storage $ = _getNestAccountantStorage();
        PerformanceFeeCheckpoint storage checkpoint = $.performanceFeeState.checkpoint;
        uint32 _oldRate = $.performanceFeeState.config.hurdleRate;
        if (_oldRate == _hurdleRate) revert("SameValue");
        uint64 _currentTime = uint64(block.timestamp);

        if (_oldRate > 0) {
            uint256 _timeDelta = _currentTime - checkpoint.hwmLastUpdateTimestamp;
            if (_timeDelta > 0) {
                uint256 _hwm = uint256(checkpoint.highWaterMark);
                checkpoint.highWaterMark = SafeCast.toUint96(_hwm + _annualize(_oldRate * _hwm, _timeDelta));
            }
        }

        checkpoint.hwmLastUpdateTimestamp = _currentTime;

        _setHurdleRate(_hurdleRate);
        emit HurdleRateUpdated(_oldRate, _hurdleRate);
    }

    function updateHoldbackRate(uint32 _holdbackRate) external requiresAuth {
        uint32 _oldRate = _getNestAccountantStorage().performanceFeeState.config.holdbackRate;
        _setHoldbackRate(_holdbackRate);
        emit HoldbackRateUpdated(_oldRate, _holdbackRate);
    }

    function updateCrystallizationWindow(uint32 _crystallizationWindow) external requiresAuth {
        uint32 _oldWindow = _getNestAccountantStorage().performanceFeeState.config.crystallizationWindow;
        _setCrystallizationWindow(_crystallizationWindow);
        if (_crystallizationWindow == 0 && _oldWindow > 0) _crystallizeMaturedBatches();
        emit CrystallizationWindowUpdated(_oldWindow, _crystallizationWindow);
    }

    function updateEpochsPerWindow(uint32 _epochsPerWindow) external requiresAuth {
        uint32 _oldEpochs = _getNestAccountantStorage().performanceFeeState.config.epochsPerWindow;
        _setEpochsPerWindow(_epochsPerWindow);
        emit EpochsPerWindowUpdated(_oldEpochs, _epochsPerWindow);
    }

    function updatePayoutAddress(address _payoutAddress) external requiresAuth {
        address _oldPayout = _getNestAccountantStorage().accountantState.payoutAddress;
        _setPayoutAddress(_payoutAddress);
        emit PayoutAddressUpdated(_oldPayout, _payoutAddress);
    }

    function setRateProviderData(address asset, bool isPeggedToBase, address rateProvider) external requiresAuth {
        if (!isPeggedToBase && rateProvider == address(0)) revert("ZeroAddress");
        _getNestAccountantStorage().rateProviderData[asset] =
            RateProviderData({isPeggedToBase: isPeggedToBase, rateProvider: rateProvider});
        emit RateProviderUpdated(asset, isPeggedToBase, rateProvider);
    }

    function getRate() public view returns (uint256 rate) {
        rate = _getNestAccountantStorage().accountantState.exchangeRate;
    }

    function getRateSafe() external view returns (uint256 rate) {
        AccountantState storage state = _getNestAccountantStorage().accountantState;
        if (state.isPaused) revert("Paused");
        rate = state.exchangeRate;
    }

    function getRateInQuote(address _quote) public view returns (uint256 _rateInQuote) {
        NestAccountantStorage storage $ = _getNestAccountantStorage();
        if (_quote == base) {
            _rateInQuote = $.accountantState.exchangeRate;
        } else {
            RateProviderData memory _data = $.rateProviderData[_quote];
            uint8 _quoteDecimals = 9;
            (uint256 _exchangeRateInQuoteDecimals,) =
                _changeDecimals($.accountantState.exchangeRate, baseDecimals, _quoteDecimals);
            if (_data.isPeggedToBase) {
                _rateInQuote = _exchangeRateInQuoteDecimals;
            } else {
                uint256 _quoteRate = _getRate(_data.rateProvider);
                uint256 _oneQuote = 10 ** _quoteDecimals;
                _rateInQuote = _oneQuote.mulDivDown(_exchangeRateInQuoteDecimals, _quoteRate);
            }
        }
    }

    function getRateInQuoteSafe(address _quote) public view returns (uint256 _rateInQuote) {
        if (_getNestAccountantStorage().accountantState.isPaused) revert("Paused");
        _rateInQuote = getRateInQuote(_quote);
    }

    function getAccountantState() public view virtual returns (AccountantState memory) {
        return _getNestAccountantStorage().accountantState;
    }

    function share() external view returns (address) {
        return SHARE;
    }

    function getPerformanceFeeConfig() public view returns (PerformanceFeeConfig memory) {
        return _getNestAccountantStorage().performanceFeeState.config;
    }

    function getPerformanceFeeCheckpoint() public view returns (PerformanceFeeCheckpoint memory) {
        return _getNestAccountantStorage().performanceFeeState.checkpoint;
    }

    function getPerformanceFeeReserve()
        public
        view
        returns (uint128 totalReserve_, uint64 batchHead_, uint64 batchTail_)
    {
        PerformanceFeeReserve storage rs = _getNestAccountantStorage().performanceFeeState.reserve;
        totalReserve_ = rs.totalReserve;
        batchHead_ = rs.batchHead;
        batchTail_ = rs.batchTail;
    }

    function totalPendingShares() external view returns (uint256) {
        return _getNestAccountantStorage().totalPendingShares;
    }

    function increaseTotalPendingShares(uint256 _amount) external requiresAuth {
        NestAccountantStorage storage $ = _getNestAccountantStorage();
        uint256 _oldPendingShares = $.totalPendingShares;
        $.totalPendingShares = _oldPendingShares + _amount;
        emit TotalPendingSharesUpdated(_oldPendingShares, $.totalPendingShares);
    }

    function decreaseTotalPendingShares(uint256 _amount) external requiresAuth {
        NestAccountantStorage storage $ = _getNestAccountantStorage();
        uint256 _oldPendingShares = $.totalPendingShares;
        if (_amount > _oldPendingShares) revert("InsufficientBalance");
        $.totalPendingShares = _oldPendingShares - _amount;
        emit TotalPendingSharesUpdated(_oldPendingShares, $.totalPendingShares);
    }

    function _accrueManagementFees(uint256 _newExchangeRate, uint256 _totalShares, uint256 _oneShare)
        internal
        returns (uint256 _postManagementFeeRate)
    {
        _postManagementFeeRate = _newExchangeRate;

        if (_totalShares > 0) {
            AccountantState storage state = _getNestAccountantStorage().accountantState;
            uint256 _rateBasis = Math.min(uint256(state.lastGrossRate), _newExchangeRate);
            uint256 _mgmtDiscount =
                _annualize(_rateBasis * uint256(state.managementFee), block.timestamp - state.lastUpdateTimestamp);
            uint256 _shareSupplyBasis = Math.min(uint256(state.totalSharesLastUpdate), _totalShares);
            uint256 _rateHaircut = _mgmtDiscount.mulDivDown(_shareSupplyBasis, _totalShares);
            _postManagementFeeRate = Math.saturatingSub(_newExchangeRate, _rateHaircut);
            uint256 _mgmtFeeBase = _rateHaircut.mulDivDown(_totalShares, _oneShare);

            if (_mgmtFeeBase > 0) {
                state.feesOwedInBase = SafeCast.toUint128(uint256(state.feesOwedInBase) + _mgmtFeeBase);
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
        NestAccountantStorage storage $ = _getNestAccountantStorage();
        PerformanceFeeConfig storage feeConfig = $.performanceFeeState.config;
        AccountantState storage state = $.accountantState;
        PerformanceFeeCheckpoint storage checkpoint = $.performanceFeeState.checkpoint;
        uint256 _hwm = uint256(checkpoint.highWaterMark);
        uint256 _totalReserve = uint256($.performanceFeeState.reserve.totalReserve);
        _postFeeRate = _postManagementFeeRate;

        uint256 _postHurdleHWM =
            _hwm + _annualize(uint256(feeConfig.hurdleRate) * _hwm, _currentTime - checkpoint.hwmLastUpdateTimestamp);

        if (feeConfig.performanceFee == 0 || _newExchangeRate <= _postHurdleHWM) {
            uint256 _clawbackRef = uint256(checkpoint.clawbackReferenceRate);

            if (_newExchangeRate >= _hwm && _clawbackRef < _postFeeRate) {
                checkpoint.clawbackReferenceRate = SafeCast.toUint96(_postFeeRate);
                return _postFeeRate;
            }

            if (_newExchangeRate < _clawbackRef && _totalReserve > 0 && _totalShares > 0) {
                uint256 _shortfallBase = (_clawbackRef - _newExchangeRate).mulDivDown(_totalShares, _oneShare);
                uint256 _clawback = Math.min(_shortfallBase, _totalReserve);
                uint256 _clawbackRate = _clawback.mulDivDown(_oneShare, _totalShares);
                if (_clawbackRate > 0) {
                    _clawbackReserve(_clawbackRate.mulDivUp(_totalShares, _oneShare));
                    _postFeeRate += _clawbackRate;
                    checkpoint.clawbackReferenceRate = SafeCast.toUint96(_newExchangeRate);
                }
            }
            return _postFeeRate;
        }

        uint256 _gain = _newExchangeRate - _postHurdleHWM;
        uint256 _gainBase = _gain.mulDivDown(_totalShares, _oneShare);
        uint256 _perfFeeBase = _gainBase.mulDivDown(feeConfig.performanceFee, DENOMINATOR);

        checkpoint.highWaterMark = SafeCast.toUint96(_newExchangeRate);
        checkpoint.hwmLastUpdateTimestamp = _currentTime;
        checkpoint.clawbackReferenceRate = SafeCast.toUint96(_postFeeRate);

        if (_perfFeeBase == 0 || _totalShares == 0) return _postFeeRate;

        uint256 _perfFeePerShare = _perfFeeBase.mulDivDown(_oneShare, _totalShares);
        _postFeeRate = Math.saturatingSub(_postManagementFeeRate, _perfFeePerShare);

        checkpoint.clawbackReferenceRate = SafeCast.toUint96(_postFeeRate);

        if (feeConfig.holdbackRate > 0 && feeConfig.crystallizationWindow > 0) {
            uint256 _holdbackBase = _perfFeeBase.mulDivDown(feeConfig.holdbackRate, DENOMINATOR);
            uint256 _credited = _perfFeeBase - _holdbackBase;
            if (_credited > 0) {
                state.feesOwedInBase = SafeCast.toUint128(uint256(state.feesOwedInBase) + _credited);
                emit FeeAccrued(uint8(FeeType.Performance), _credited);
            }
            _holdbackReserve(_holdbackBase, _currentTime);
        } else if (_perfFeeBase > 0) {
            state.feesOwedInBase = SafeCast.toUint128(uint256(state.feesOwedInBase) + _perfFeeBase);
            emit FeeAccrued(uint8(FeeType.Performance), _perfFeeBase);
        }
    }

    function _annualize(uint256 _value, uint256 _timeElapsed) internal pure returns (uint256) {
        return _value.mulDivDown(_timeElapsed, DENOMINATOR * ONE_YEAR);
    }

    function _crystallizeMaturedBatches() internal {
        NestAccountantStorage storage $ = _getNestAccountantStorage();
        PerformanceFeeReserve storage rs = $.performanceFeeState.reserve;
        uint32 _window = $.performanceFeeState.config.crystallizationWindow;

        if (rs.batchHead == rs.batchTail) return;

        uint64 _head = rs.batchHead;
        uint64 _tail = rs.batchTail;
        uint256 _crystallized = 0;
        uint64 _startHead = _head;

        while (_head < _tail) {
            ReserveBatch storage _batch = rs.batches[_head];
            if (_window > 0 && uint256(_batch.timestamp) + uint256(_window) > block.timestamp) break;
            _crystallized += _batch.amount;
            delete rs.batches[_head];
            _head++;
        }

        if (_head != _startHead) rs.batchHead = _head;

        if (_crystallized > 0) {
            rs.totalReserve -= SafeCast.toUint128(_crystallized);
            $.accountantState.feesOwedInBase = SafeCast.toUint128(uint256($.accountantState.feesOwedInBase) + _crystallized);
            emit FeeAccrued(uint8(FeeType.Performance), _crystallized);
        }
    }

    function _holdbackReserve(uint256 _amount, uint64 _currentTime) internal {
        if (_amount == 0) return;

        NestAccountantStorage storage $ = _getNestAccountantStorage();
        PerformanceFeeReserve storage rs = $.performanceFeeState.reserve;
        uint256 _epochDuration = _getEpochDuration();
        uint64 _tail = rs.batchTail;

        if (_tail > rs.batchHead) {
            ReserveBatch storage _lastBatch = rs.batches[_tail - 1];
            if (_epochDuration > 0 && _currentTime / _epochDuration == _lastBatch.timestamp / _epochDuration) {
                _lastBatch.amount += SafeCast.toUint128(_amount);
                _lastBatch.timestamp = _currentTime;
                rs.totalReserve += SafeCast.toUint128(_amount);
                return;
            }
        }

        rs.batches[_tail].amount = SafeCast.toUint128(_amount);
        rs.batches[_tail].timestamp = _currentTime;
        rs.batchTail = _tail + 1;
        rs.totalReserve += SafeCast.toUint128(_amount);
    }

    function _clawbackReserve(uint256 _amount) internal {
        PerformanceFeeReserve storage rs = _getNestAccountantStorage().performanceFeeState.reserve;
        uint64 _tail = rs.batchTail;
        uint64 _head = rs.batchHead;
        uint256 _remaining = _amount;

        while (_remaining > 0 && _tail > _head) {
            _tail--;
            ReserveBatch storage _batch = rs.batches[_tail];
            if (_batch.amount <= _remaining) {
                _remaining -= _batch.amount;
                delete rs.batches[_tail];
            } else {
                _batch.amount -= uint128(_remaining);
                _remaining = 0;
                _tail++;
            }
        }

        rs.batchTail = _tail;
        rs.totalReserve -= SafeCast.toUint128(_amount);
    }

    function _getEpochDuration() internal view returns (uint256) {
        PerformanceFeeConfig storage feeConfig = _getNestAccountantStorage().performanceFeeState.config;
        if (feeConfig.crystallizationWindow == 0 || feeConfig.epochsPerWindow == 0) return 0;
        uint256 _duration = uint256(feeConfig.crystallizationWindow) / uint256(feeConfig.epochsPerWindow);
        return _duration > 1 days ? _duration : 1 days;
    }

    function _setMinimumUpdateDelayInSeconds(uint32 _minimumUpdateDelayInSeconds) internal {
        if (_minimumUpdateDelayInSeconds > UPDATE_DELAY_CAP) revert("UpdateDelayTooLarge");
        _getNestAccountantStorage().accountantState.minimumUpdateDelayInSeconds = _minimumUpdateDelayInSeconds;
    }

    function _setAllowedExchangeRateChangeUpper(uint32 _allowedExchangeRateChangeUpper) internal {
        if (_allowedExchangeRateChangeUpper < DENOMINATOR) revert("UpperBoundTooSmall");
        _getNestAccountantStorage().accountantState.allowedExchangeRateChangeUpper = _allowedExchangeRateChangeUpper;
    }

    function _setAllowedExchangeRateChangeLower(uint32 _allowedExchangeRateChangeLower) internal {
        if (_allowedExchangeRateChangeLower > DENOMINATOR) revert("LowerBoundTooLarge");
        _getNestAccountantStorage().accountantState.allowedExchangeRateChangeLower = _allowedExchangeRateChangeLower;
    }

    function _setManagementFee(uint32 _managementFee) internal {
        if (_managementFee > MANAGEMENT_FEE_CAP) revert("ManagementFeeTooLarge");
        _getNestAccountantStorage().accountantState.managementFee = _managementFee;
    }

    function _setPerformanceFee(uint32 _performanceFee) internal {
        if (_performanceFee > PERFORMANCE_FEE_CAP) revert("PerformanceFeeTooLarge");
        _getNestAccountantStorage().performanceFeeState.config.performanceFee = _performanceFee;
    }

    function _setHurdleRate(uint32 _hurdleRate) internal {
        if (_hurdleRate > HURDLE_RATE_CAP) revert("HurdleRateTooLarge");
        _getNestAccountantStorage().performanceFeeState.config.hurdleRate = _hurdleRate;
    }

    function _setHoldbackRate(uint32 _holdbackRate) internal {
        if (_holdbackRate > DENOMINATOR) revert("HoldbackRateTooLarge");
        _getNestAccountantStorage().performanceFeeState.config.holdbackRate = _holdbackRate;
    }

    function _setCrystallizationWindow(uint32 _crystallizationWindow) internal {
        if (_crystallizationWindow > CRYSTALLIZATION_WINDOW_CAP) revert("CrystallizationWindowTooLarge");
        _getNestAccountantStorage().performanceFeeState.config.crystallizationWindow = _crystallizationWindow;
    }

    function _setEpochsPerWindow(uint32 _epochsPerWindow) internal {
        if (_epochsPerWindow > EPOCHS_PER_WINDOW_CAP) revert("EpochsPerWindowTooLarge");
        _getNestAccountantStorage().performanceFeeState.config.epochsPerWindow = _epochsPerWindow;
    }

    function _setPayoutAddress(address _payoutAddress) internal {
        if (_payoutAddress == address(0)) revert("ZeroAddress");
        _getNestAccountantStorage().accountantState.payoutAddress = _payoutAddress;
    }

    function _changeDecimals(uint256 _amount, uint8 _fromDecimals, uint8 _toDecimals)
        internal
        pure
        returns (uint256 _amountAdjusted, uint256 _remainder)
    {
        if (_fromDecimals == _toDecimals) {
            _amountAdjusted = _amount;
        } else if (_fromDecimals < _toDecimals) {
            _amountAdjusted = _amount * 10 ** (_toDecimals - _fromDecimals);
        } else {
            _amountAdjusted = _amount / 10 ** (_fromDecimals - _toDecimals);
            _remainder = _amount % 10 ** (_fromDecimals - _toDecimals);
        }
    }

    function _getRate(address rateProvider) internal view returns (uint256) {
        return 1e6;
    }

    function _transferFrom(address token, address from, address to, uint256 amount) internal {
        // SPL token transfer logic would go here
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
    function toUint128(uint256 value) internal pure returns (uint128) {
        require(value <= type(uint128).max, "SafeCast: value doesn't fit in 128 bits");
        return uint128(value);
    }

    function toUint96(uint256 value) internal pure returns (uint96) {
        require(value <= type(uint96).max, "SafeCast: value doesn't fit in 96 bits");
        return uint96(value);
    }
}

library FixedPointMathLib {
    function mulDivDown(uint256 x, uint256 y, uint256 denominator) internal pure returns (uint256) {
        return (x * y) / denominator;
    }

    function mulDivUp(uint256 x, uint256 y, uint256 denominator) internal pure returns (uint256) {
        return (x * y + denominator - 1) / denominator;
    }
}