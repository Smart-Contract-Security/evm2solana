// SPDX-License-Identifier: AGPL-3.0-only
pragma solidity ^0.8.0;

interface IERC20 {
    function totalSupply() external view returns (uint256);
    function balanceOf(address account) external view returns (uint256);
    function transfer(address to, uint256 amount) external returns (bool);
    function allowance(address owner, address spender) external view returns (uint256);
    function approve(address spender, uint256 amount) external returns (bool);
    function transferFrom(address from, address to, uint256 amount) external returns (bool);
}

interface IRateProvider {
    function getRate() external view returns (uint256);
}

library SafeERC20 {
    function safeTransferFrom(IERC20 token, address from, address to, uint256 value) internal {
        require(token.transferFrom(from, to, value), "SafeERC20: transferFrom failed");
    }
}

library FixedPointMathLib {
    function mulDivDown(uint256 x, uint256 y, uint256 denominator) internal pure returns (uint256 z) {
        require(denominator > 0, "division by zero");
        z = (x * y) / denominator;
    }
}

library Math {
    enum Rounding { Floor, Ceil }
    function min(uint256 a, uint256 b) internal pure returns (uint256) {
        return a < b ? a : b;
    }
}

library NestVaultAccountingLogic {
    function convertToAssets(uint256 shares, uint256 rate, address shareToken, Math.Rounding) internal pure returns (uint256) {
        return FixedPointMathLib.mulDivDown(shares, rate, 10 ** 18);
    }
}

library Errors {
    error ZeroAddress();
    error InvalidRate();
    error Paused();
    error ZeroFeesOwed();
    error OnlyCallableByNestShare();
    error MinimumUpdateDelayNotPassed();
    error RateOutOfBounds();
    error UpdateDelayTooLarge();
    error UpperBoundTooSmall();
    error LowerBoundTooLarge();
    error ManagementFeeTooLarge();
    error InsufficientBalance();
}

contract AuthUpgradeable {
    address public owner;
    address public authority;
    bool private _initialized;

    modifier requiresAuth() {
        _;
    }

    modifier initializer() {
        require(!_initialized, "already initialized");
        _initialized = true;
        _;
    }

    function __Auth_init(address _owner, address _authority) internal {
        owner = _owner;
        authority = _authority;
    }

    function _disableInitializers() internal {
        _initialized = true;
    }
}

contract NestAccountant is AuthUpgradeable {
    using NestVaultAccountingLogic for uint256;
    using FixedPointMathLib for uint256;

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
        IRateProvider rateProvider;
    }

    struct NestAccountantStorage {
        AccountantState accountantState;
        mapping(address => RateProviderData) rateProviderData;
        uint256 totalPendingShares;
    }

    ERC20 public base;
    uint8 public baseDecimals;
    address internal SHARE;

    uint256 internal constant DENOMINATOR = 1e6;
    uint256 internal constant MANAGEMENT_FEE_CAP = 0.2e6;
    uint256 internal constant ONE_YEAR = 365 days;
    uint256 internal constant UPDATE_DELAY_CAP = 14 days;

    NestAccountantStorage private _storage;

    event FeesClaimed(address indexed feeAsset, uint256 amount);
    event TotalPendingSharesUpdated(uint256 oldPendingShares, uint256 newPendingShares);
    event PausedEvent();
    event UnpausedEvent();
    event DelayInSecondsUpdated(uint32 oldDelay, uint32 newDelay);
    event UpperBoundUpdated(uint32 oldBound, uint32 newBound);
    event LowerBoundUpdated(uint32 oldBound, uint32 newBound);
    event ManagementFeeUpdated(uint32 oldFee, uint32 newFee);
    event PayoutAddressUpdated(address oldPayout, address newPayout);
    event RateProviderUpdated(address asset, bool isPegged, address rateProvider);
    event ExchangeRateUpdated(uint96 oldRate, uint96 newRate, uint64 currentTime);
    event ExchangeRateUpdatePaused(uint96 oldRate, uint96 newRate, uint64 currentTime);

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
        address _owner
    ) external virtual initializer {
        if (_startingExchangeRate == 0) {
            revert Errors.InvalidRate();
        }
        if (_owner == address(0)) {
            revert Errors.ZeroAddress();
        }
        AccountantState storage accountantState = _storage.accountantState;
        accountantState.lastUpdateTimestamp = uint64(block.timestamp);
        accountantState.totalSharesLastUpdate = _toUint128(_totalSharesLastUpdate);
        accountantState.exchangeRate = _startingExchangeRate;
        _setPayoutAddress(accountantState, _payoutAddress);
        _setAllowedExchangeRateChangeUpper(accountantState, _allowedExchangeRateChangeUpper);
        _setAllowedExchangeRateChangeLower(accountantState, _allowedExchangeRateChangeLower);
        _setMinimumUpdateDelayInSeconds(accountantState, _minimumUpdateDelayInSeconds);
        _setManagementFee(accountantState, _managementFee);

        __Auth_init(_owner, address(0));
    }

    function version() public pure returns (string memory) {
        return "1.1.0";
    }

    function claimFees(address _feeAsset) external {
        if (msg.sender != SHARE) {
            revert Errors.OnlyCallableByNestShare();
        }

        AccountantState storage accountantState = _storage.accountantState;

        if (accountantState.isPaused) revert Errors.Paused();
        if (accountantState.feesOwedInBase == 0) {
            revert Errors.ZeroFeesOwed();
        }

        uint256 _feesOwedInFeeAsset;
        uint256 _remainder;
        if (_feeAsset == address(base)) {
            _feesOwedInFeeAsset = accountantState.feesOwedInBase;
        } else {
            RateProviderData storage _data = _storage.rateProviderData[_feeAsset];
            uint8 _feeAssetDecimals = ERC20(_feeAsset).decimals();
            (uint256 _feesOwedInBaseUsingFeeAssetDecimals, uint256 remainder_) =
                _changeDecimals(accountantState.feesOwedInBase, baseDecimals, _feeAssetDecimals);
            _remainder = remainder_;
            if (_data.isPeggedToBase) {
                _feesOwedInFeeAsset = _feesOwedInBaseUsingFeeAssetDecimals;
            } else {
                uint256 _rate = _data.rateProvider.getRate();
                _feesOwedInFeeAsset = _feesOwedInBaseUsingFeeAssetDecimals.mulDivDown(10 ** _feeAssetDecimals, _rate);
            }
        }

        accountantState.feesOwedInBase = _toUint128(_remainder);
        SafeERC20.safeTransferFrom(
            IERC20(_feeAsset), SHARE, accountantState.payoutAddress, _feesOwedInFeeAsset
        );

        emit FeesClaimed(_feeAsset, _feesOwedInFeeAsset);
    }

    function pause() external requiresAuth {
        _storage.accountantState.isPaused = true;
        emit PausedEvent();
    }

    function unpause() external requiresAuth {
        _storage.accountantState.isPaused = false;
        emit UnpausedEvent();
    }

    function updateDelay(uint32 _minimumUpdateDelayInSeconds) external requiresAuth {
        AccountantState storage accountantState = _storage.accountantState;
        uint32 _oldDelay = accountantState.minimumUpdateDelayInSeconds;
        _setMinimumUpdateDelayInSeconds(accountantState, _minimumUpdateDelayInSeconds);
        emit DelayInSecondsUpdated(_oldDelay, _minimumUpdateDelayInSeconds);
    }

    function updateUpper(uint32 _allowedExchangeRateChangeUpper) external requiresAuth {
        AccountantState storage accountantState = _storage.accountantState;
        uint32 _oldBound = accountantState.allowedExchangeRateChangeUpper;
        _setAllowedExchangeRateChangeUpper(accountantState, _allowedExchangeRateChangeUpper);
        emit UpperBoundUpdated(_oldBound, _allowedExchangeRateChangeUpper);
    }

    function updateLower(uint32 _allowedExchangeRateChangeLower) external requiresAuth {
        AccountantState storage accountantState = _storage.accountantState;
        uint32 _oldBound = accountantState.allowedExchangeRateChangeLower;
        _setAllowedExchangeRateChangeLower(accountantState, _allowedExchangeRateChangeLower);
        emit LowerBoundUpdated(_oldBound, _allowedExchangeRateChangeLower);
    }

    function updateManagementFee(uint32 _managementFee) external virtual requiresAuth {
        AccountantState storage accountantState = _storage.accountantState;
        uint32 _oldFee = accountantState.managementFee;

        _accrueManagementFees(accountantState, uint64(block.timestamp), accountantState.exchangeRate);

        _setManagementFee(accountantState, _managementFee);
        emit ManagementFeeUpdated(_oldFee, _managementFee);
    }

    function updatePayoutAddress(address _payoutAddress) external requiresAuth {
        AccountantState storage accountantState = _storage.accountantState;
        address _oldPayout = accountantState.payoutAddress;
        _setPayoutAddress(accountantState, _payoutAddress);
        emit PayoutAddressUpdated(_oldPayout, _payoutAddress);
    }

    function setRateProviderData(address asset, bool isPeggedToBase, address rateProvider) external requiresAuth {
        if (!isPeggedToBase && rateProvider == address(0)) revert Errors.ZeroAddress();
        _storage.rateProviderData[asset] =
            RateProviderData({isPeggedToBase: isPeggedToBase, rateProvider: IRateProvider(rateProvider)});
        emit RateProviderUpdated(asset, isPeggedToBase, rateProvider);
    }

    function updateExchangeRate(uint96 _newExchangeRate) external requiresAuth {
        AccountantState storage accountantState = _storage.accountantState;
        uint64 _currentTime = uint64(block.timestamp);

        uint256 _currentExchangeRate = accountantState.exchangeRate;

        if (_currentTime < accountantState.lastUpdateTimestamp + accountantState.minimumUpdateDelayInSeconds) {
            revert Errors.MinimumUpdateDelayNotPassed();
        }
        if (
            _newExchangeRate
                    > _currentExchangeRate.mulDivDown(accountantState.allowedExchangeRateChangeUpper, DENOMINATOR)
                || _newExchangeRate
                    < _currentExchangeRate.mulDivDown(accountantState.allowedExchangeRateChangeLower, DENOMINATOR)
        ) {
            revert Errors.RateOutOfBounds();
        }

        _accrueManagementFees(accountantState, _currentTime, _newExchangeRate);

        accountantState.exchangeRate = _newExchangeRate;

        emit ExchangeRateUpdated(uint96(_currentExchangeRate), _newExchangeRate, _currentTime);
    }

    function getRate() public view returns (uint256 rate) {
        rate = _storage.accountantState.exchangeRate;
    }

    function getRateSafe() external view returns (uint256 rate) {
        if (_storage.accountantState.isPaused) {
            revert Errors.Paused();
        }
        rate = _storage.accountantState.exchangeRate;
    }

    function getRateInQuote(address _quote) public view returns (uint256 _rateInQuote) {
        AccountantState storage accountantState = _storage.accountantState;
        if (_quote == address(base)) {
            _rateInQuote = accountantState.exchangeRate;
        } else {
            RateProviderData storage _data = _storage.rateProviderData[_quote];
            uint8 _quoteDecimals = ERC20(_quote).decimals();
            (uint256 _exchangeRateInQuoteDecimals,) =
                _changeDecimals(accountantState.exchangeRate, baseDecimals, _quoteDecimals);
            if (_data.isPeggedToBase) {
                _rateInQuote = _exchangeRateInQuoteDecimals;
            } else {
                uint256 _quoteRate = _data.rateProvider.getRate();
                uint256 _oneQuote = 10 ** _quoteDecimals;
                _rateInQuote = _oneQuote.mulDivDown(_exchangeRateInQuoteDecimals, _quoteRate);
            }
        }
    }

    function getRateInQuoteSafe(address _quote) public view returns (uint256 _rateInQuote) {
        if (_storage.accountantState.isPaused) {
            revert Errors.Paused();
        }
        _rateInQuote = getRateInQuote(_quote);
    }

    function getAccountantState() public view virtual returns (AccountantState memory) {
        return _storage.accountantState;
    }

    function share() external view returns (address) {
        return SHARE;
    }

    function totalPendingShares() external view returns (uint256) {
        return _storage.totalPendingShares;
    }

    function increaseTotalPendingShares(uint256 _amount) external requiresAuth {
        uint256 _oldPendingShares = _storage.totalPendingShares;
        _storage.totalPendingShares = _oldPendingShares + _amount;
        emit TotalPendingSharesUpdated(_oldPendingShares, _storage.totalPendingShares);
    }

    function decreaseTotalPendingShares(uint256 _amount) external requiresAuth {
        uint256 _oldPendingShares = _storage.totalPendingShares;
        if (_amount > _oldPendingShares) {
            revert Errors.InsufficientBalance();
        }
        _storage.totalPendingShares = _oldPendingShares - _amount;
        emit TotalPendingSharesUpdated(_oldPendingShares, _storage.totalPendingShares);
    }

    function _setMinimumUpdateDelayInSeconds(
        AccountantState storage accountantState,
        uint32 _minimumUpdateDelayInSeconds
    ) internal {
        if (_minimumUpdateDelayInSeconds > UPDATE_DELAY_CAP) {
            revert Errors.UpdateDelayTooLarge();
        }
        accountantState.minimumUpdateDelayInSeconds = _minimumUpdateDelayInSeconds;
    }

    function _setAllowedExchangeRateChangeUpper(
        AccountantState storage accountantState,
        uint32 _allowedExchangeRateChangeUpper
    ) internal {
        if (_allowedExchangeRateChangeUpper < DENOMINATOR) {
            revert Errors.UpperBoundTooSmall();
        }
        accountantState.allowedExchangeRateChangeUpper = _allowedExchangeRateChangeUpper;
    }

    function _setAllowedExchangeRateChangeLower(
        AccountantState storage accountantState,
        uint32 _allowedExchangeRateChangeLower
    ) internal {
        if (_allowedExchangeRateChangeLower > DENOMINATOR) {
            revert Errors.LowerBoundTooLarge();
        }
        accountantState.allowedExchangeRateChangeLower = _allowedExchangeRateChangeLower;
    }

    function _setManagementFee(AccountantState storage accountantState, uint32 _managementFee) internal {
        if (_managementFee > MANAGEMENT_FEE_CAP) {
            revert Errors.ManagementFeeTooLarge();
        }
        accountantState.managementFee = _managementFee;
    }

    function _setPayoutAddress(AccountantState storage accountantState, address _payoutAddress) internal {
        if (_payoutAddress == address(0)) {
            revert Errors.ZeroAddress();
        }
        accountantState.payoutAddress = _payoutAddress;
    }

    function _updateAccountingCheckpoints(
        AccountantState storage accountantState,
        uint64 _currentTime,
        uint256 _currentTotalShares
    ) internal {
        accountantState.lastUpdateTimestamp = _currentTime;
        accountantState.totalSharesLastUpdate = _toUint128(_currentTotalShares);
    }

    function _accrueManagementFees(
        AccountantState storage accountantState,
        uint64 _currentTime,
        uint256 _newExchangeRate
    ) internal {
        uint256 _currentTotalShares = IERC20(SHARE).totalSupply();
        uint256 _timeDelta = _currentTime - accountantState.lastUpdateTimestamp;
        uint256 _shareSupplyToUse = Math.min(uint256(accountantState.totalSharesLastUpdate), _currentTotalShares);
        uint256 _rateToAccrueOn = Math.min(uint256(accountantState.exchangeRate), _newExchangeRate);

        uint256 _assets = _shareSupplyToUse.convertToAssets(_rateToAccrueOn, SHARE, Math.Rounding.Floor);
        uint256 _managementFeesAnnual = _assets.mulDivDown(accountantState.managementFee, DENOMINATOR);

        uint256 _feesOwedInBase = uint256(accountantState.feesOwedInBase);
        _feesOwedInBase += _managementFeesAnnual.mulDivDown(_timeDelta, ONE_YEAR);

        accountantState.feesOwedInBase = _toUint128(_feesOwedInBase);
        accountantState.lastUpdateTimestamp = _currentTime;
        accountantState.totalSharesLastUpdate = _toUint128(_currentTotalShares);
    }

    function _toUint128(uint256 _value) internal pure returns (uint128 _value128) {
        _value128 = _value > type(uint128).max ? type(uint128).max : uint128(_value);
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
}