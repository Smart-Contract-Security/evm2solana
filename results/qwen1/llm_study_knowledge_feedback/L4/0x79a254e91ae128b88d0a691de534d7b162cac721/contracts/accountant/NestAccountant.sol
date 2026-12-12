contract NestAccountant {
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
    }

    struct RateProviderData {
        bool isPeggedToBase;
        address rateProvider;
    }

    struct NestAccountantStorage {
        AccountantState accountantState;
        mapping(address => RateProviderData) rateProviderData;
        uint64 totalPendingShares;
    }

    address public base;
    uint8 public baseDecimals;
    address internal SHARE;
    address public owner;
    bool private _initialized;

    uint64 internal constant DENOMINATOR = 1e6;
    uint64 internal constant MANAGEMENT_FEE_CAP = 0.2e6;
    uint64 internal constant ONE_YEAR = 365 days;
    uint64 internal constant UPDATE_DELAY_CAP = 14 days;

    event FeesClaimed(address feeAsset, uint64 amount);
    event TotalPendingSharesUpdated(uint64 oldPendingShares, uint64 newPendingShares);
    event Paused();
    event Unpaused();
    event DelayInSecondsUpdated(uint32 oldDelay, uint32 newDelay);
    event UpperBoundUpdated(uint32 oldBound, uint32 newBound);
    event LowerBoundUpdated(uint32 oldBound, uint32 newBound);
    event ManagementFeeUpdated(uint32 oldFee, uint32 newFee);
    event PayoutAddressUpdated(address oldPayout, address newPayout);
    event RateProviderUpdated(address asset, bool isPegged, address rateProvider);
    event ExchangeRateUpdated(uint96 oldRate, uint96 newRate, uint64 currentTime);
    event ExchangeRateUpdatePaused(uint96 oldRate, uint96 newRate, uint64 currentTime);

    @payer(payer)
    @space(512)
    constructor(address _base, address _share, address payer) {
        require(_base != address(0));
        require(_share != address(0));
        base = _base;
        SHARE = _share;
        owner = payer;
        _initialized = false;
    }

    function _getNestAccountantStorage() internal view returns (NestAccountantStorage storage) {
        return tx.accounts.dataAccount.data;
    }

    function initialize(
        uint64 _totalSharesLastUpdate,
        address _payoutAddress,
        uint96 _startingExchangeRate,
        uint32 _allowedExchangeRateChangeUpper,
        uint32 _allowedExchangeRateChangeLower,
        uint32 _minimumUpdateDelayInSeconds,
        uint32 _managementFee,
        address _owner
    ) external virtual {
        require(!_initialized);
        require(_startingExchangeRate != 0);
        require(_owner != address(0));
        _initialized = true;

        NestAccountantStorage storage $ = _getNestAccountantStorage();
        AccountantState storage accountantState = $.accountantState;
        accountantState.lastUpdateTimestamp = uint64(block.timestamp);
        accountantState.totalSharesLastUpdate = _toUint128(_totalSharesLastUpdate);
        accountantState.exchangeRate = _startingExchangeRate;
        _setPayoutAddress(accountantState, _payoutAddress);
        _setAllowedExchangeRateChangeUpper(accountantState, _allowedExchangeRateChangeUpper);
        _setAllowedExchangeRateChangeLower(accountantState, _allowedExchangeRateChangeLower);
        _setMinimumUpdateDelayInSeconds(accountantState, _minimumUpdateDelayInSeconds);
        _setManagementFee(accountantState, _managementFee);
        owner = _owner;
    }

    function version() public pure returns (string memory) {
        return "1.1.0";
    }

    function claimFees(address _feeAsset) external {
        require(tx.accounts.signer.key == SHARE);

        NestAccountantStorage storage $ = _getNestAccountantStorage();
        AccountantState storage accountantState = $.accountantState;

        require(!accountantState.isPaused);
        require(accountantState.feesOwedInBase != 0);

        uint64 _feesOwedInFeeAsset;
        uint64 _remainder;
        if (_feeAsset == base) {
            _feesOwedInFeeAsset = accountantState.feesOwedInBase;
        } else {
            RateProviderData storage _data = $.rateProviderData[_feeAsset];
            (uint64 _feesOwedInBaseUsingFeeAssetDecimals, uint64 remainder_) =
                _changeDecimals(accountantState.feesOwedInBase, baseDecimals, baseDecimals);
            _remainder = remainder_;
            if (_data.isPeggedToBase) {
                _feesOwedInFeeAsset = _feesOwedInBaseUsingFeeAssetDecimals;
            } else {
                _feesOwedInFeeAsset = _feesOwedInBaseUsingFeeAssetDecimals;
            }
        }

        accountantState.feesOwedInBase = _toUint128(_remainder);

        emit FeesClaimed(_feeAsset, _feesOwedInFeeAsset);
    }

    function pause() external {
        require(tx.accounts.signer.key == owner);
        _getNestAccountantStorage().accountantState.isPaused = true;
        emit Paused();
    }

    function unpause() external {
        require(tx.accounts.signer.key == owner);
        _getNestAccountantStorage().accountantState.isPaused = false;
        emit Unpaused();
    }

    function updateDelay(uint32 _minimumUpdateDelayInSeconds) external {
        require(tx.accounts.signer.key == owner);
        AccountantState storage accountantState = _getNestAccountantStorage().accountantState;
        uint32 _oldDelay = accountantState.minimumUpdateDelayInSeconds;
        _setMinimumUpdateDelayInSeconds(accountantState, _minimumUpdateDelayInSeconds);
        emit DelayInSecondsUpdated(_oldDelay, _minimumUpdateDelayInSeconds);
    }

    function updateUpper(uint32 _allowedExchangeRateChangeUpper) external {
        require(tx.accounts.signer.key == owner);
        AccountantState storage accountantState = _getNestAccountantStorage().accountantState;
        uint32 _oldBound = accountantState.allowedExchangeRateChangeUpper;
        _setAllowedExchangeRateChangeUpper(accountantState, _allowedExchangeRateChangeUpper);
        emit UpperBoundUpdated(_oldBound, _allowedExchangeRateChangeUpper);
    }

    function updateLower(uint32 _allowedExchangeRateChangeLower) external {
        require(tx.accounts.signer.key == owner);
        AccountantState storage accountantState = _getNestAccountantStorage().accountantState;
        uint32 _oldBound = accountantState.allowedExchangeRateChangeLower;
        _setAllowedExchangeRateChangeLower(accountantState, _allowedExchangeRateChangeLower);
        emit LowerBoundUpdated(_oldBound, _allowedExchangeRateChangeLower);
    }

    function updateManagementFee(uint32 _managementFee) external virtual {
        require(tx.accounts.signer.key == owner);
        AccountantState storage accountantState = _getNestAccountantStorage().accountantState;
        uint32 _oldFee = accountantState.managementFee;

        _accrueManagementFees(accountantState, uint64(block.timestamp), accountantState.exchangeRate);

        _setManagementFee(accountantState, _managementFee);
        emit ManagementFeeUpdated(_oldFee, _managementFee);
    }

    function updatePayoutAddress(address _payoutAddress) external {
        require(tx.accounts.signer.key == owner);
        AccountantState storage accountantState = _getNestAccountantStorage().accountantState;
        address _oldPayout = accountantState.payoutAddress;
        _setPayoutAddress(accountantState, _payoutAddress);
        emit PayoutAddressUpdated(_oldPayout, _payoutAddress);
    }

    function setRateProviderData(address asset, bool isPeggedToBase, address rateProvider) external {
        require(tx.accounts.signer.key == owner);
        require(isPeggedToBase || rateProvider != address(0));
        _getNestAccountantStorage().rateProviderData[asset] =
            RateProviderData({isPeggedToBase: isPeggedToBase, rateProvider: rateProvider});
        emit RateProviderUpdated(asset, isPeggedToBase, rateProvider);
    }

    function updateExchangeRate(uint96 _newExchangeRate) external {
        require(tx.accounts.signer.key == owner);
        AccountantState storage accountantState = _getNestAccountantStorage().accountantState;
        uint64 _currentTime = uint64(block.timestamp);

        uint64 _currentExchangeRate = accountantState.exchangeRate;

        require(_currentTime >= accountantState.lastUpdateTimestamp + accountantState.minimumUpdateDelayInSeconds);
        require(
            _newExchangeRate <= _mulDivDown(_currentExchangeRate, accountantState.allowedExchangeRateChangeUpper, DENOMINATOR)
        );
        require(
            _newExchangeRate >= _mulDivDown(_currentExchangeRate, accountantState.allowedExchangeRateChangeLower, DENOMINATOR)
        );

        _accrueManagementFees(accountantState, _currentTime, _newExchangeRate);

        accountantState.exchangeRate = _newExchangeRate;

        emit ExchangeRateUpdated(uint96(_currentExchangeRate), _newExchangeRate, _currentTime);
    }

    function getRate() public view returns (uint64 rate) {
        NestAccountantStorage storage $ = _getNestAccountantStorage();
        rate = $.accountantState.exchangeRate;
    }

    function getRateSafe() external view returns (uint64 rate) {
        NestAccountantStorage storage $ = _getNestAccountantStorage();
        require(!$.accountantState.isPaused);
        rate = $.accountantState.exchangeRate;
    }

    function getRateInQuote(address _quote) public view returns (uint64 _rateInQuote) {
        NestAccountantStorage storage $ = _getNestAccountantStorage();
        AccountantState storage accountantState = $.accountantState;
        if (_quote == base) {
            _rateInQuote = accountantState.exchangeRate;
        } else {
            RateProviderData storage _data = $.rateProviderData[_quote];
            (uint64 _exchangeRateInQuoteDecimals,) =
                _changeDecimals(accountantState.exchangeRate, baseDecimals, baseDecimals);
            if (_data.isPeggedToBase) {
                _rateInQuote = _exchangeRateInQuoteDecimals;
            } else {
                _rateInQuote = _exchangeRateInQuoteDecimals;
            }
        }
    }

    function getRateInQuoteSafe(address _quote) public view returns (uint64 _rateInQuote) {
        NestAccountantStorage storage $ = _getNestAccountantStorage();
        require(!$.accountantState.isPaused);
        _rateInQuote = getRateInQuote(_quote);
    }

    function getAccountantState() public view virtual returns (AccountantState memory) {
        NestAccountantStorage storage $ = _getNestAccountantStorage();
        return $.accountantState;
    }

    function share() external view returns (address) {
        return SHARE;
    }

    function totalPendingShares() external view returns (uint64) {
        return _getNestAccountantStorage().totalPendingShares;
    }

    function increaseTotalPendingShares(uint64 _amount) external {
        require(tx.accounts.signer.key == owner);
        NestAccountantStorage storage $ = _getNestAccountantStorage();
        uint64 _oldPendingShares = $.totalPendingShares;
        $.totalPendingShares = _oldPendingShares + _amount;
        emit TotalPendingSharesUpdated(_oldPendingShares, $.totalPendingShares);
    }

    function decreaseTotalPendingShares(uint64 _amount) external {
        require(tx.accounts.signer.key == owner);
        NestAccountantStorage storage $ = _getNestAccountantStorage();
        uint64 _oldPendingShares = $.totalPendingShares;
        require(_amount <= _oldPendingShares);
        $.totalPendingShares = _oldPendingShares - _amount;
        emit TotalPendingSharesUpdated(_oldPendingShares, $.totalPendingShares);
    }

    function _setMinimumUpdateDelayInSeconds(
        AccountantState storage accountantState,
        uint32 _minimumUpdateDelayInSeconds
    ) internal {
        require(_minimumUpdateDelayInSeconds <= UPDATE_DELAY_CAP);
        accountantState.minimumUpdateDelayInSeconds = _minimumUpdateDelayInSeconds;
    }

    function _setAllowedExchangeRateChangeUpper(
        AccountantState storage accountantState,
        uint32 _allowedExchangeRateChangeUpper
    ) internal {
        require(_allowedExchangeRateChangeUpper >= DENOMINATOR);
        accountantState.allowedExchangeRateChangeUpper = _allowedExchangeRateChangeUpper;
    }

    function _setAllowedExchangeRateChangeLower(
        AccountantState storage accountantState,
        uint32 _allowedExchangeRateChangeLower
    ) internal {
        require(_allowedExchangeRateChangeLower <= DENOMINATOR);
        accountantState.allowedExchangeRateChangeLower = _allowedExchangeRateChangeLower;
    }

    function _setManagementFee(AccountantState storage accountantState, uint32 _managementFee) internal {
        require(_managementFee <= MANAGEMENT_FEE_CAP);
        accountantState.managementFee = _managementFee;
    }

    function _setPayoutAddress(AccountantState storage accountantState, address _payoutAddress) internal {
        require(_payoutAddress != address(0));
        accountantState.payoutAddress = _payoutAddress;
    }

    function _updateAccountingCheckpoints(
        AccountantState storage accountantState,
        uint64 _currentTime,
        uint64 _currentTotalShares
    ) internal {
        accountantState.lastUpdateTimestamp = _currentTime;
        accountantState.totalSharesLastUpdate = _toUint128(_currentTotalShares);
    }

    function _accrueManagementFees(
        AccountantState storage accountantState,
        uint64 _currentTime,
        uint64 _newExchangeRate
    ) internal {
        uint64 _timeDelta = _currentTime - accountantState.lastUpdateTimestamp;
        uint64 _shareSupplyToUse = _min64(uint64(accountantState.totalSharesLastUpdate), 0);
        uint64 _rateToAccrueOn = _min64(uint64(accountantState.exchangeRate), _newExchangeRate);

        uint64 _assets = _mulDivDown(_shareSupplyToUse, _rateToAccrueOn, 10 ** baseDecimals);
        uint64 _managementFeesAnnual = _mulDivDown(_assets, accountantState.managementFee, DENOMINATOR);

        uint64 _feesOwedInBase = uint64(accountantState.feesOwedInBase);
        _feesOwedInBase += _mulDivDown(_managementFeesAnnual, _timeDelta, ONE_YEAR);

        accountantState.feesOwedInBase = _toUint128(_feesOwedInBase);
        accountantState.lastUpdateTimestamp = _currentTime;
        accountantState.totalSharesLastUpdate = _toUint128(0);
    }

    function _toUint128(uint64 _value) internal pure returns (uint128 _value128) {
        _value128 = uint128(_value);
    }

    function _changeDecimals(uint64 _amount, uint8 _fromDecimals, uint8 _toDecimals)
        internal
        pure
        returns (uint64 _amountAdjusted, uint64 _remainder)
    {
        if (_fromDecimals == _toDecimals) {
            _amountAdjusted = _amount;
        } else if (_fromDecimals < _toDecimals) {
            _amountAdjusted = _amount * uint64(10 ** (_toDecimals - _fromDecimals));
        } else {
            uint64 divisor = uint64(10 ** (_fromDecimals - _toDecimals));
            _amountAdjusted = _amount / divisor;
            _remainder = _amount % divisor;
        }
    }

    function _mulDivDown(uint64 x, uint64 y, uint64 d) internal pure returns (uint64) {
        return (x * y) / d;
    }

    function _min64(uint64 a, uint64 b) internal pure returns (uint64) {
        return a < b ? a : b;
    }
}