// SPDX-License-Identifier: BSD-3-Clause

import {AccountMeta, AccountInfo} from "solana";

enum MathError {
    NO_ERROR,
    DIVISION_BY_ZERO,
    INTEGER_OVERFLOW,
    INTEGER_UNDERFLOW
}

struct Exp {
    uint64 mantissa;
}

interface ComptrollerLike {
    function transferAllowed(address mToken, address src, address dst, uint64 amount) external returns (uint64);
    function mintAllowed(address mToken, address minter, uint64 amount) external returns (uint64);
    function redeemAllowed(address mToken, address redeemer, uint64 amount) external returns (uint64);
    function borrowAllowed(address mToken, address borrower, uint64 amount) external returns (uint64);
    function repayBorrowAllowed(address mToken, address payer, address borrower, uint64 amount) external returns (uint64);
    function liquidateBorrowAllowed(address mTokenBorrowed, address mTokenCollateral, address liquidator, address borrower, uint64 amount) external returns (uint64);
    function seizeAllowed(address mTokenCollateral, address mTokenBorrowed, address liquidator, address borrower, uint64 amount) external returns (uint64);
    function liquidateCalculateSeizeTokens(address mTokenBorrowed, address mTokenCollateral, uint64 actualRepayAmount) external returns (uint64, uint64);
    function redeemVerify(address mToken, address redeemer, uint64 redeemAmount, uint64 redeemTokens) external;
    function isComptroller() external returns (bool);
}

interface InterestRateModelLike {
    function getBorrowRate(uint64 cash, uint64 borrows, uint64 reserves) external returns (uint64);
    function getSupplyRate(uint64 cash, uint64 borrows, uint64 reserves, uint64 reserveFactorMantissa) external returns (uint64);
    function isInterestRateModel() external returns (bool);
}

interface MTokenLike {
    function accrueInterest() external returns (uint64);
    function accrualBlockTimestamp() external view returns (uint64);
    function balanceOf(address owner) external view returns (uint64);
}

enum Error {
    NO_ERROR,
    UNAUTHORIZED,
    COMPTROLLER_REJECTION,
    COMPTROLLER_CALCULATION_ERROR,
    TOKEN_INSUFFICIENT_CASH,
    TOKEN_TRANSFER_IN_FAILED,
    TOKEN_TRANSFER_OUT_FAILED,
    MARKET_NOT_FRESH,
    BAD_INPUT,
    INVALID_ACCOUNT_PAIR,
    INVALID_CLOSE_AMOUNT_REQUESTED,
    MATH_ERROR
}

enum FailureInfo {
    TRANSFER_COMPTROLLER_REJECTION,
    TRANSFER_NOT_ALLOWED,
    TRANSFER_NOT_ENOUGH,
    TRANSFER_TOO_MUCH,
    MINT_ACCRUE_INTEREST_FAILED,
    MINT_COMPTROLLER_REJECTION,
    MINT_FRESHNESS_CHECK,
    MINT_EXCHANGE_RATE_READ_FAILED,
    REDEEM_ACCRUE_INTEREST_FAILED,
    REDEEM_COMPTROLLER_REJECTION,
    REDEEM_FRESHNESS_CHECK,
    REDEEM_EXCHANGE_RATE_READ_FAILED,
    REDEEM_EXCHANGE_TOKENS_CALCULATION_FAILED,
    REDEEM_EXCHANGE_AMOUNT_CALCULATION_FAILED,
    REDEEM_TRANSFER_OUT_NOT_POSSIBLE,
    REDEEM_NEW_TOTAL_SUPPLY_CALCULATION_FAILED,
    REDEEM_NEW_ACCOUNT_BALANCE_CALCULATION_FAILED,
    BORROW_ACCRUE_INTEREST_FAILED,
    BORROW_COMPTROLLER_REJECTION,
    BORROW_FRESHNESS_CHECK,
    BORROW_CASH_NOT_AVAILABLE,
    BORROW_ACCUMULATED_BALANCE_CALCULATION_FAILED,
    BORROW_NEW_ACCOUNT_BORROW_BALANCE_CALCULATION_FAILED,
    BORROW_NEW_TOTAL_BALANCE_CALCULATION_FAILED,
    REPAY_BORROW_ACCRUE_INTEREST_FAILED,
    REPAY_BORROW_COMPTROLLER_REJECTION,
    REPAY_BORROW_FRESHNESS_CHECK,
    REPAY_BORROW_ACCUMULATED_BALANCE_CALCULATION_FAILED,
    REPAY_BEHALF_ACCRUE_INTEREST_FAILED,
    LIQUIDATE_ACCRUE_BORROW_INTEREST_FAILED,
    LIQUIDATE_ACCRUE_COLLATERAL_INTEREST_FAILED,
    LIQUIDATE_COMPTROLLER_REJECTION,
    LIQUIDATE_FRESHNESS_CHECK,
    LIQUIDATE_COLLATERAL_FRESHNESS_CHECK,
    LIQUIDATE_LIQUIDATOR_IS_BORROWER,
    LIQUIDATE_CLOSE_AMOUNT_IS_ZERO,
    LIQUIDATE_CLOSE_AMOUNT_IS_UINT_MAX,
    LIQUIDATE_REPAY_BORROW_FRESH_FAILED,
    LIQUIDATE_SEIZE_COMPTROLLER_REJECTION,
    LIQUIDATE_SEIZE_LIQUIDATOR_IS_BORROWER,
    LIQUIDATE_SEIZE_BALANCE_DECREMENT_FAILED,
    LIQUIDATE_SEIZE_BALANCE_INCREMENT_FAILED,
    SET_PENDING_ADMIN_OWNER_CHECK,
    ACCEPT_ADMIN_PENDING_ADMIN_CHECK,
    SET_COMPTROLLER_OWNER_CHECK,
    SET_RESERVE_FACTOR_ACCRUE_INTEREST_FAILED,
    SET_RESERVE_FACTOR_ADMIN_CHECK,
    SET_RESERVE_FACTOR_FRESH_CHECK,
    SET_RESERVE_FACTOR_BOUNDS_CHECK,
    ADD_RESERVES_ACCRUE_INTEREST_FAILED,
    ADD_RESERVES_FRESH_CHECK,
    REDUCE_RESERVES_ACCRUE_INTEREST_FAILED,
    REDUCE_RESERVES_ADMIN_CHECK,
    REDUCE_RESERVES_FRESH_CHECK,
    REDUCE_RESERVES_CASH_NOT_AVAILABLE,
    REDUCE_RESERVES_VALIDATION,
    SET_INTEREST_RATE_MODEL_ACCRUE_INTEREST_FAILED,
    SET_INTEREST_RATE_MODEL_OWNER_CHECK,
    SET_INTEREST_RATE_MODEL_FRESH_CHECK,
    SET_PROTOCOL_SEIZE_SHARE_ACCRUE_INTEREST_FAILED,
    SET_PROTOCOL_SEIZE_SHARE_OWNER_CHECK,
    SET_PROTOCOL_SEIZE_SHARE_FRESH_CHECK,
    ACCRUE_INTEREST_SIMPLE_INTEREST_FACTOR_CALCULATION_FAILED,
    ACCRUE_INTEREST_ACCUMULATED_INTEREST_CALCULATION_FAILED,
    ACCRUE_INTEREST_NEW_TOTAL_BORROWS_CALCULATION_FAILED,
    ACCRUE_INTEREST_NEW_TOTAL_RESERVES_CALCULATION_FAILED,
    ACCRUE_INTEREST_NEW_BORROW_INDEX_CALCULATION_FAILED
}

abstract contract MToken {
    string public name;
    string public symbol;
    uint8 public decimals;
    uint64 public initialExchangeRateMantissa;
    uint64 public accrualBlockTimestamp;
    uint64 public borrowIndex;
    uint64 public totalBorrows;
    uint64 public totalReserves;
    uint64 public totalSupply;
    uint64 public reserveFactorMantissa;
    uint64 public protocolSeizeShareMantissa;
    uint64 public borrowRateMaxMantissa;
    uint64 public reserveFactorMaxMantissa;
    address public admin;
    address public pendingAdmin;
    bool internal _notEntered;

    address public comptroller;
    address public interestRateModel;

    mapping(address => uint64) public accountTokens;
    mapping(address => mapping(address => uint64)) public transferAllowances;

    struct BorrowSnapshot {
        uint64 principal;
        uint64 interestIndex;
    }
    mapping(address => BorrowSnapshot) public accountBorrows;

    event Transfer(address from, address to, uint64 amount);
    event Approval(address owner, address spender, uint64 amount);
    event Mint(address minter, uint64 mintAmount, uint64 mintTokens);
    event Redeem(address redeemer, uint64 redeemAmount, uint64 redeemTokens);
    event Borrow(address borrower, uint64 borrowAmount, uint64 accountBorrows, uint64 totalBorrows);
    event RepayBorrow(address payer, address borrower, uint64 repayAmount, uint64 accountBorrows, uint64 totalBorrows);
    event LiquidateBorrow(address liquidator, address borrower, uint64 repayAmount, address mTokenCollateral, uint64 seizeTokens);
    event AccrueInterest(uint64 cashPrior, uint64 interestAccumulated, uint64 borrowIndex, uint64 totalBorrows);
    event NewPendingAdmin(address oldPendingAdmin, address newPendingAdmin);
    event NewAdmin(address oldAdmin, address newAdmin);
    event NewComptroller(address oldComptroller, address newComptroller);
    event NewMarketInterestRateModel(address oldInterestRateModel, address newInterestRateModel);
    event NewReserveFactor(uint64 oldReserveFactorMantissa, uint64 newReserveFactorMantissa);
    event ReservesAdded(address benefactor, uint64 addAmount, uint64 newTotalReserves);
    event ReservesReduced(address admin, uint64 reduceAmount, uint64 newTotalReserves);
    event NewProtocolSeizeShare(uint64 oldProtocolSeizeShareMantissa, uint64 newProtocolSeizeShareMantissa);

    uint64 constant mantissaOne = 1e18;

    function initialize(
        address comptroller_,
        address interestRateModel_,
        uint64 initialExchangeRateMantissa_,
        string memory name_,
        string memory symbol_,
        uint8 decimals_
    ) public virtual {
        require(tx.accounts.admin.key == admin);
        require(accrualBlockTimestamp == 0 && borrowIndex == 0);

        initialExchangeRateMantissa = initialExchangeRateMantissa_;
        require(initialExchangeRateMantissa > 0);

        uint64 err = _setComptroller(comptroller_);
        require(err == uint64(Error.NO_ERROR));

        accrualBlockTimestamp = getBlockTimestamp();
        borrowIndex = mantissaOne;

        err = _setInterestRateModelFresh(interestRateModel_);
        require(err == uint64(Error.NO_ERROR));

        name = name_;
        symbol = symbol_;
        decimals = decimals_;

        _notEntered = true;
    }

    function fail(Error err, FailureInfo info) internal pure returns (uint64) {
        return uint64(err);
    }

    function failOpaque(Error err, FailureInfo info, uint64 opaqueError) internal pure returns (uint64) {
        return uint64(err);
    }

    function subUInt(uint64 a, uint64 b) internal pure returns (MathError, uint64) {
        if (b > a) return (MathError.INTEGER_UNDERFLOW, 0);
        return (MathError.NO_ERROR, a - b);
    }

    function addUInt(uint64 a, uint64 b) internal pure returns (MathError, uint64) {
        uint64 c = a + b;
        if (c < a) return (MathError.INTEGER_OVERFLOW, 0);
        return (MathError.NO_ERROR, c);
    }

    function mulUInt(uint64 a, uint64 b) internal pure returns (MathError, uint64) {
        if (a == 0) return (MathError.NO_ERROR, 0);
        uint64 c = a * b;
        if (c / a != b) return (MathError.INTEGER_OVERFLOW, 0);
        return (MathError.NO_ERROR, c);
    }

    function divUInt(uint64 a, uint64 b) internal pure returns (MathError, uint64) {
        if (b == 0) return (MathError.DIVISION_BY_ZERO, 0);
        return (MathError.NO_ERROR, a / b);
    }

    function addThenSubUInt(uint64 a, uint64 b, uint64 c) internal pure returns (MathError, uint64) {
        (MathError err, uint64 sum) = addUInt(a, b);
        if (err != MathError.NO_ERROR) return (err, 0);
        return subUInt(sum, c);
    }

    function mulScalar(Exp memory e, uint64 scalar) internal pure returns (MathError, Exp memory) {
        (MathError err, uint64 result) = mulUInt(e.mantissa, scalar);
        return (err, Exp({mantissa: result}));
    }

    function mulScalarTruncate(Exp memory e, uint64 scalar) internal pure returns (MathError, uint64) {
        (MathError err, uint64 product) = mulUInt(e.mantissa, scalar);
        if (err != MathError.NO_ERROR) return (err, 0);
        return (MathError.NO_ERROR, product / mantissaOne);
    }

    function mulScalarTruncateAddUInt(Exp memory e, uint64 scalar, uint64 addend) internal pure returns (MathError, uint64) {
        (MathError err, uint64 product) = mulScalarTruncate(e, scalar);
        if (err != MathError.NO_ERROR) return (err, 0);
        return addUInt(product, addend);
    }

    function divScalarByExpTruncate(uint64 scalar, Exp memory divisor) internal pure returns (MathError, uint64) {
        (MathError err, uint64 numerator) = mulUInt(scalar, mantissaOne);
        if (err != MathError.NO_ERROR) return (err, 0);
        return divUInt(numerator, divisor.mantissa);
    }

    function getExp(uint64 num, uint64 den) internal pure returns (MathError, Exp memory) {
        (MathError err, uint64 scaledNum) = mulUInt(num, mantissaOne);
        if (err != MathError.NO_ERROR) return (err, Exp({mantissa: 0}));
        (err, uint64 result) = divUInt(scaledNum, den);
        return (err, Exp({mantissa: result}));
    }

    function mul_(uint64 a, Exp memory b) internal pure returns (uint64) {
        return a * b.mantissa / mantissaOne;
    }

    function sub_(uint64 a, uint64 b) internal pure returns (uint64) {
        return a - b;
    }

    function add_(uint64 a, uint64 b) internal pure returns (uint64) {
        return a + b;
    }

    function mul_ScalarTruncate(Exp memory e, uint64 scalar) internal pure returns (uint64) {
        return e.mantissa * scalar / mantissaOne;
    }

    function transferTokens(
        address spender,
        address src,
        address dst,
        uint64 tokens
    ) internal returns (uint64) {
        uint64 allowed = ComptrollerLike(comptroller).transferAllowed(
            tx.accounts.dataAccount.key,
            src,
            dst,
            tokens
        );
        if (allowed != 0) {
            return failOpaque(Error.COMPTROLLER_REJECTION, FailureInfo.TRANSFER_COMPTROLLER_REJECTION, allowed);
        }

        if (src == dst) {
            return fail(Error.BAD_INPUT, FailureInfo.TRANSFER_NOT_ALLOWED);
        }

        uint64 startingAllowance = 0;
        if (spender == src) {
            startingAllowance = type(uint64).max;
        } else {
            startingAllowance = transferAllowances[src][spender];
        }

        MathError mathErr;
        uint64 allowanceNew;
        uint64 srcTokensNew;
        uint64 dstTokensNew;

        (mathErr, allowanceNew) = subUInt(startingAllowance, tokens);
        if (mathErr != MathError.NO_ERROR) {
            return fail(Error.MATH_ERROR, FailureInfo.TRANSFER_NOT_ALLOWED);
        }

        (mathErr, srcTokensNew) = subUInt(accountTokens[src], tokens);
        if (mathErr != MathError.NO_ERROR) {
            return fail(Error.MATH_ERROR, FailureInfo.TRANSFER_NOT_ENOUGH);
        }

        (mathErr, dstTokensNew) = addUInt(accountTokens[dst], tokens);
        if (mathErr != MathError.NO_ERROR) {
            return fail(Error.MATH_ERROR, FailureInfo.TRANSFER_TOO_MUCH);
        }

        accountTokens[src] = srcTokensNew;
        accountTokens[dst] = dstTokensNew;

        if (startingAllowance != type(uint64).max) {
            transferAllowances[src][spender] = allowanceNew;
        }

        emit Transfer(src, dst, tokens);

        return uint64(Error.NO_ERROR);
    }

    /// @param dst writable=true signer=false
    function transfer(
        address dst,
        uint64 amount
    ) external virtual nonReentrant returns (bool) {
        return transferTokens(tx.accounts.payer.key, tx.accounts.payer.key, dst, amount) == uint64(Error.NO_ERROR);
    }

    /// @param src writable=true signer=false
    /// @param dst writable=true signer=false
    function transferFrom(
        address src,
        address dst,
        uint64 amount
    ) external virtual nonReentrant returns (bool) {
        return transferTokens(tx.accounts.payer.key, src, dst, amount) == uint64(Error.NO_ERROR);
    }

    /// @param spender writable=true signer=false
    function approve(
        address spender,
        uint64 amount
    ) external virtual returns (bool) {
        address src = tx.accounts.payer.key;
        transferAllowances[src][spender] = amount;
        emit Approval(src, spender, amount);
        return true;
    }

    function allowance(
        address owner,
        address spender
    ) external view virtual returns (uint64) {
        return transferAllowances[owner][spender];
    }

    function balanceOf(address owner) external view virtual returns (uint64) {
        return accountTokens[owner];
    }

    function balanceOfUnderlying(
        address owner
    ) external virtual returns (uint64) {
        Exp memory exchangeRate = Exp({mantissa: exchangeRateCurrent()});
        (MathError mErr, uint64 balance) = mulScalarTruncate(exchangeRate, accountTokens[owner]);
        require(mErr == MathError.NO_ERROR);
        return balance;
    }

    function getAccountSnapshot(
        address account
    ) external view virtual returns (uint64, uint64, uint64, uint64) {
        uint64 mTokenBalance = accountTokens[account];
        uint64 borrowBalance;
        uint64 exchangeRateMantissa;

        MathError mErr;

        (mErr, borrowBalance) = borrowBalanceStoredInternal(account);
        if (mErr != MathError.NO_ERROR) {
            return (uint64(Error.MATH_ERROR), 0, 0, 0);
        }

        (mErr, exchangeRateMantissa) = exchangeRateStoredInternal();
        if (mErr != MathError.NO_ERROR) {
            return (uint64(Error.MATH_ERROR), 0, 0, 0);
        }

        return (uint64(Error.NO_ERROR), mTokenBalance, borrowBalance, exchangeRateMantissa);
    }

    function getBlockTimestamp() internal view virtual returns (uint64) {
        return block.timestamp;
    }

    function borrowRatePerTimestamp() external view virtual returns (uint64) {
        return InterestRateModelLike(interestRateModel).getBorrowRate(getCashPrior(), totalBorrows, totalReserves);
    }

    function supplyRatePerTimestamp() external view virtual returns (uint64) {
        return InterestRateModelLike(interestRateModel).getSupplyRate(getCashPrior(), totalBorrows, totalReserves, reserveFactorMantissa);
    }

    function totalBorrowsCurrent() external virtual nonReentrant returns (uint64) {
        require(accrueInterest() == uint64(Error.NO_ERROR));
        return totalBorrows;
    }

    function borrowBalanceCurrent(
        address account
    ) external virtual nonReentrant returns (uint64) {
        require(accrueInterest() == uint64(Error.NO_ERROR));
        return borrowBalanceStored(account);
    }

    function borrowBalanceStored(
        address account
    ) public view virtual returns (uint64) {
        (MathError err, uint64 result) = borrowBalanceStoredInternal(account);
        require(err == MathError.NO_ERROR);
        return result;
    }

    function borrowBalanceStoredInternal(
        address account
    ) internal view returns (MathError, uint64) {
        MathError mathErr;
        uint64 principalTimesIndex;
        uint64 result;

        BorrowSnapshot storage borrowSnapshot = accountBorrows[account];

        if (borrowSnapshot.principal == 0) {
            return (MathError.NO_ERROR, 0);
        }

        (mathErr, principalTimesIndex) = mulUInt(borrowSnapshot.principal, borrowIndex);
        if (mathErr != MathError.NO_ERROR) {
            return (mathErr, 0);
        }

        (mathErr, result) = divUInt(principalTimesIndex, borrowSnapshot.interestIndex);
        if (mathErr != MathError.NO_ERROR) {
            return (mathErr, 0);
        }

        return (MathError.NO_ERROR, result);
    }

    function exchangeRateCurrent() public virtual nonReentrant returns (uint64) {
        require(accrueInterest() == uint64(Error.NO_ERROR));
        return exchangeRateStored();
    }

    function exchangeRateStored() public view virtual returns (uint64) {
        (MathError err, uint64 result) = exchangeRateStoredInternal();
        require(err == MathError.NO_ERROR);
        return result;
    }

    function exchangeRateStoredInternal() internal view virtual returns (MathError, uint64) {
        uint64 _totalSupply = totalSupply;
        if (_totalSupply == 0) {
            return (MathError.NO_ERROR, initialExchangeRateMantissa);
        } else {
            uint64 totalCash = getCashPrior();
            uint64 cashPlusBorrowsMinusReserves;
            Exp memory exchangeRate;
            MathError mathErr;

            (mathErr, cashPlusBorrowsMinusReserves) = addThenSubUInt(totalCash, totalBorrows, totalReserves);
            if (mathErr != MathError.NO_ERROR) {
                return (mathErr, 0);
            }

            (mathErr, exchangeRate) = getExp(cashPlusBorrowsMinusReserves, _totalSupply);
            if (mathErr != MathError.NO_ERROR) {
                return (mathErr, 0);
            }

            return (MathError.NO_ERROR, exchangeRate.mantissa);
        }
    }

    function getCash() external view virtual returns (uint64) {
        return getCashPrior();
    }

    function accrueInterest() public virtual returns (uint64) {
        uint64 currentBlockTimestamp = getBlockTimestamp();
        uint64 accrualBlockTimestampPrior = accrualBlockTimestamp;

        if (accrualBlockTimestampPrior == currentBlockTimestamp) {
            return uint64(Error.NO_ERROR);
        }

        uint64 cashPrior = getCashPrior();
        uint64 borrowsPrior = totalBorrows;
        uint64 reservesPrior = totalReserves;
        uint64 borrowIndexPrior = borrowIndex;

        uint64 borrowRateMantissa = InterestRateModelLike(interestRateModel).getBorrowRate(cashPrior, borrowsPrior, reservesPrior);
        require(borrowRateMantissa <= borrowRateMaxMantissa);

        (MathError mathErr, uint64 blockDelta) = subUInt(currentBlockTimestamp, accrualBlockTimestampPrior);
        require(mathErr == MathError.NO_ERROR);

        Exp memory simpleInterestFactor;
        uint64 interestAccumulated;
        uint64 totalBorrowsNew;
        uint64 totalReservesNew;
        uint64 borrowIndexNew;

        (mathErr, simpleInterestFactor) = mulScalar(Exp({mantissa: borrowRateMantissa}), blockDelta);
        if (mathErr != MathError.NO_ERROR) {
            return failOpaque(Error.MATH_ERROR, FailureInfo.ACCRUE_INTEREST_SIMPLE_INTEREST_FACTOR_CALCULATION_FAILED, uint64(mathErr));
        }

        (mathErr, interestAccumulated) = mulScalarTruncate(simpleInterestFactor, borrowsPrior);
        if (mathErr != MathError.NO_ERROR) {
            return failOpaque(Error.MATH_ERROR, FailureInfo.ACCRUE_INTEREST_ACCUMULATED_INTEREST_CALCULATION_FAILED, uint64(mathErr));
        }

        (mathErr, totalBorrowsNew) = addUInt(interestAccumulated, borrowsPrior);
        if (mathErr != MathError.NO_ERROR) {
            return failOpaque(Error.MATH_ERROR, FailureInfo.ACCRUE_INTEREST_NEW_TOTAL_BORROWS_CALCULATION_FAILED, uint64(mathErr));
        }

        (mathErr, totalReservesNew) = mulScalarTruncateAddUInt(Exp({mantissa: reserveFactorMantissa}), interestAccumulated, reservesPrior);
        if (mathErr != MathError.NO_ERROR) {
            return failOpaque(Error.MATH_ERROR, FailureInfo.ACCRUE_INTEREST_NEW_TOTAL_RESERVES_CALCULATION_FAILED, uint64(mathErr));
        }

        (mathErr, borrowIndexNew) = mulScalarTruncateAddUInt(simpleInterestFactor, borrowIndexPrior, borrowIndexPrior);
        if (mathErr != MathError.NO_ERROR) {
            return failOpaque(Error.MATH_ERROR, FailureInfo.ACCRUE_INTEREST_NEW_BORROW_INDEX_CALCULATION_FAILED, uint64(mathErr));
        }

        accrualBlockTimestamp = currentBlockTimestamp;
        borrowIndex = borrowIndexNew;
        totalBorrows = totalBorrowsNew;
        totalReserves = totalReservesNew;

        emit AccrueInterest(cashPrior, interestAccumulated, borrowIndexNew, totalBorrowsNew);

        return uint64(Error.NO_ERROR);
    }

    function mintInternal(uint64 mintAmount) internal nonReentrant returns (uint64, uint64) {
        uint64 error = accrueInterest();
        if (error != uint64(Error.NO_ERROR)) {
            return (fail(Error(error), FailureInfo.MINT_ACCRUE_INTEREST_FAILED), 0);
        }
        return mintFresh(tx.accounts.payer.key, mintAmount);
    }

    struct MintLocalVars {
        Error err;
        MathError mathErr;
        uint64 exchangeRateMantissa;
        uint64 mintTokens;
        uint64 totalSupplyNew;
        uint64 accountTokensNew;
        uint64 actualMintAmount;
    }

    function mintFresh(address minter, uint64 mintAmount) internal returns (uint64, uint64) {
        uint64 allowed = ComptrollerLike(comptroller).mintAllowed(tx.accounts.dataAccount.key, minter, mintAmount);
        if (allowed != 0) {
            return (failOpaque(Error.COMPTROLLER_REJECTION, FailureInfo.MINT_COMPTROLLER_REJECTION, allowed), 0);
        }

        if (accrualBlockTimestamp != getBlockTimestamp()) {
            return (fail(Error.MARKET_NOT_FRESH, FailureInfo.MINT_FRESHNESS_CHECK), 0);
        }

        MintLocalVars memory vars;

        (vars.mathErr, vars.exchangeRateMantissa) = exchangeRateStoredInternal();
        if (vars.mathErr != MathError.NO_ERROR) {
            return (failOpaque(Error.MATH_ERROR, FailureInfo.MINT_EXCHANGE_RATE_READ_FAILED, uint64(vars.mathErr)), 0);
        }

        vars.actualMintAmount = doTransferIn(minter, mintAmount);

        (vars.mathErr, vars.mintTokens) = divScalarByExpTruncate(vars.actualMintAmount, Exp({mantissa: vars.exchangeRateMantissa}));
        require(vars.mathErr == MathError.NO_ERROR);

        (vars.mathErr, vars.totalSupplyNew) = addUInt(totalSupply, vars.mintTokens);
        require(vars.mathErr == MathError.NO_ERROR);

        (vars.mathErr, vars.accountTokensNew) = addUInt(accountTokens[minter], vars.mintTokens);
        require(vars.mathErr == MathError.NO_ERROR);

        totalSupply = vars.totalSupplyNew;
        accountTokens[minter] = vars.accountTokensNew;

        emit Mint(minter, vars.actualMintAmount, vars.mintTokens);
        emit Transfer(tx.accounts.dataAccount.key, minter, vars.mintTokens);

        return (uint64(Error.NO_ERROR), vars.actualMintAmount);
    }

    function redeemInternal(uint64 redeemTokens) internal nonReentrant returns (uint64) {
        uint64 error = accrueInterest();
        if (error != uint64(Error.NO_ERROR)) {
            return fail(Error(error), FailureInfo.REDEEM_ACCRUE_INTEREST_FAILED);
        }
        return redeemFresh(tx.accounts.payer.key, redeemTokens, 0);
    }

    function redeemUnderlyingInternal(uint64 redeemAmount) internal nonReentrant returns (uint64) {
        uint64 error = accrueInterest();
        if (error != uint64(Error.NO_ERROR)) {
            return fail(Error(error), FailureInfo.REDEEM_ACCRUE_INTEREST_FAILED);
        }
        return redeemFresh(tx.accounts.payer.key, 0, redeemAmount);
    }

    struct RedeemLocalVars {
        Error err;
        MathError mathErr;
        uint64 exchangeRateMantissa;
        uint64 redeemTokens;
        uint64 redeemAmount;
        uint64 totalSupplyNew;
        uint64 accountTokensNew;
    }

    function redeemFresh(address redeemer, uint64 redeemTokensIn, uint64 redeemAmountIn) internal returns (uint64) {
        require(redeemTokensIn == 0 || redeemAmountIn == 0);

        RedeemLocalVars memory vars;

        (vars.mathErr, vars.exchangeRateMantissa) = exchangeRateStoredInternal();
        if (vars.mathErr != MathError.NO_ERROR) {
            return failOpaque(Error.MATH_ERROR, FailureInfo.REDEEM_EXCHANGE_RATE_READ_FAILED, uint64(vars.mathErr));
        }

        if (redeemTokensIn > 0) {
            if (redeemTokensIn == type(uint64).max) {
                vars.redeemTokens = accountTokens[redeemer];
            } else {
                vars.redeemTokens = redeemTokensIn;
            }

            (vars.mathErr, vars.redeemAmount) = mulScalarTruncate(Exp({mantissa: vars.exchangeRateMantissa}), vars.redeemTokens);
            if (vars.mathErr != MathError.NO_ERROR) {
                return failOpaque(Error.MATH_ERROR, FailureInfo.REDEEM_EXCHANGE_TOKENS_CALCULATION_FAILED, uint64(vars.mathErr));
            }
        } else {
            if (redeemAmountIn == type(uint64).max) {
                vars.redeemTokens = accountTokens[redeemer];
                (vars.mathErr, vars.redeemAmount) = mulScalarTruncate(Exp({mantissa: vars.exchangeRateMantissa}), vars.redeemTokens);
                if (vars.mathErr != MathError.NO_ERROR) {
                    return failOpaque(Error.MATH_ERROR, FailureInfo.REDEEM_EXCHANGE_TOKENS_CALCULATION_FAILED, uint64(vars.mathErr));
                }
            } else {
                vars.redeemAmount = redeemAmountIn;
                (vars.mathErr, vars.redeemTokens) = divScalarByExpTruncate(redeemAmountIn, Exp({mantissa: vars.exchangeRateMantissa}));
                if (vars.mathErr != MathError.NO_ERROR) {
                    return failOpaque(Error.MATH_ERROR, FailureInfo.REDEEM_EXCHANGE_AMOUNT_CALCULATION_FAILED, uint64(vars.mathErr));
                }
            }
        }

        uint64 allowed = ComptrollerLike(comptroller).redeemAllowed(tx.accounts.dataAccount.key, redeemer, vars.redeemTokens);
        if (allowed != 0) {
            return failOpaque(Error.COMPTROLLER_REJECTION, FailureInfo.REDEEM_COMPTROLLER_REJECTION, allowed);
        }

        if (accrualBlockTimestamp != getBlockTimestamp()) {
            return fail(Error.MARKET_NOT_FRESH, FailureInfo.REDEEM_FRESHNESS_CHECK);
        }

        (vars.mathErr, vars.totalSupplyNew) = subUInt(totalSupply, vars.redeemTokens);
        if (vars.mathErr != MathError.NO_ERROR) {
            return failOpaque(Error.MATH_ERROR, FailureInfo.REDEEM_NEW_TOTAL_SUPPLY_CALCULATION_FAILED, uint64(vars.mathErr));
        }

        (vars.mathErr, vars.accountTokensNew) = subUInt(accountTokens[redeemer], vars.redeemTokens);
        if (vars.mathErr != MathError.NO_ERROR) {
            return failOpaque(Error.MATH_ERROR, FailureInfo.REDEEM_NEW_ACCOUNT_BALANCE_CALCULATION_FAILED, uint64(vars.mathErr));
        }

        if (getCashPrior() < vars.redeemAmount) {
            return fail(Error.TOKEN_INSUFFICIENT_CASH, FailureInfo.REDEEM_TRANSFER_OUT_NOT_POSSIBLE);
        }

        totalSupply = vars.totalSupplyNew;
        accountTokens[redeemer] = vars.accountTokensNew;

        emit Transfer(redeemer, tx.accounts.dataAccount.key, vars.redeemTokens);
        emit Redeem(redeemer, vars.redeemAmount, vars.redeemTokens);

        ComptrollerLike(comptroller).redeemVerify(tx.accounts.dataAccount.key, redeemer, vars.redeemAmount, vars.redeemTokens);

        doTransferOut(redeemer, vars.redeemAmount);

        return uint64(Error.NO_ERROR);
    }

    function borrowInternal(uint64 borrowAmount) internal nonReentrant returns (uint64) {
        uint64 error = accrueInterest();
        if (error != uint64(Error.NO_ERROR)) {
            return fail(Error(error), FailureInfo.BORROW_ACCRUE_INTEREST_FAILED);
        }
        return borrowFresh(tx.accounts.payer.key, borrowAmount);
    }

    struct BorrowLocalVars {
        MathError mathErr;
        uint64 accountBorrows;
        uint64 accountBorrowsNew;
        uint64 totalBorrowsNew;
    }

    function borrowFresh(address borrower, uint64 borrowAmount) internal returns (uint64) {
        uint64 allowed = ComptrollerLike(comptroller).borrowAllowed(tx.accounts.dataAccount.key, borrower, borrowAmount);
        if (allowed != 0) {
            return failOpaque(Error.COMPTROLLER_REJECTION, FailureInfo.BORROW_COMPTROLLER_REJECTION, allowed);
        }

        if (accrualBlockTimestamp != getBlockTimestamp()) {
            return fail(Error.MARKET_NOT_FRESH, FailureInfo.BORROW_FRESHNESS_CHECK);
        }

        if (getCashPrior() < borrowAmount) {
            return fail(Error.TOKEN_INSUFFICIENT_CASH, FailureInfo.BORROW_CASH_NOT_AVAILABLE);
        }

        BorrowLocalVars memory vars;

        (vars.mathErr, vars.accountBorrows) = borrowBalanceStoredInternal(borrower);
        if (vars.mathErr != MathError.NO_ERROR) {
            return failOpaque(Error.MATH_ERROR, FailureInfo.BORROW_ACCUMULATED_BALANCE_CALCULATION_FAILED, uint64(vars.mathErr));
        }

        (vars.mathErr, vars.accountBorrowsNew) = addUInt(vars.accountBorrows, borrowAmount);
        if (vars.mathErr != MathError.NO_ERROR) {
            return failOpaque(Error.MATH_ERROR, FailureInfo.BORROW_NEW_ACCOUNT_BORROW_BALANCE_CALCULATION_FAILED, uint64(vars.mathErr));
        }

        (vars.mathErr, vars.totalBorrowsNew) = addUInt(totalBorrows, borrowAmount);
        if (vars.mathErr != MathError.NO_ERROR) {
            return failOpaque(Error.MATH_ERROR, FailureInfo.BORROW_NEW_TOTAL_BALANCE_CALCULATION_FAILED, uint64(vars.mathErr));
        }

        accountBorrows[borrower].principal = vars.accountBorrowsNew;
        accountBorrows[borrower].interestIndex = borrowIndex;
        totalBorrows = vars.totalBorrowsNew;

        emit Borrow(borrower, borrowAmount, vars.accountBorrowsNew, vars.totalBorrowsNew);

        doTransferOut(borrower, borrowAmount);

        return uint64(Error.NO_ERROR);
    }

    function repayBorrowInternal(uint64 repayAmount) internal nonReentrant returns (uint64, uint64) {
        uint64 error = accrueInterest();
        if (error != uint64(Error.NO_ERROR)) {
            return (fail(Error(error), FailureInfo.REPAY_BORROW_ACCRUE_INTEREST_FAILED), 0);
        }
        return repayBorrowFresh(tx.accounts.payer.key, tx.accounts.payer.key, repayAmount);
    }

    function repayBorrowBehalfInternal(address borrower, uint64 repayAmount) internal nonReentrant returns (uint64, uint64) {
        uint64 error = accrueInterest();
        if (error != uint64(Error.NO_ERROR)) {
            return (fail(Error(error), FailureInfo.REPAY_BEHALF_ACCRUE_INTEREST_FAILED), 0);
        }
        return repayBorrowFresh(tx.accounts.payer.key, borrower, repayAmount);
    }

    struct RepayBorrowLocalVars {
        Error err;
        MathError mathErr;
        uint64 repayAmount;
        uint64 borrowerIndex;
        uint64 accountBorrows;
        uint64 accountBorrowsNew;
        uint64 totalBorrowsNew;
        uint64 actualRepayAmount;
    }

    function repayBorrowFresh(address payer, address borrower, uint64 repayAmount) internal returns (uint64, uint64) {
        uint64 allowed = ComptrollerLike(comptroller).repayBorrowAllowed(tx.accounts.dataAccount.key, payer, borrower, repayAmount);
        if (allowed != 0) {
            return (failOpaque(Error.COMPTROLLER_REJECTION, FailureInfo.REPAY_BORROW_COMPTROLLER_REJECTION, allowed), 0);
        }

        if (accrualBlockTimestamp != getBlockTimestamp()) {
            return (fail(Error.MARKET_NOT_FRESH, FailureInfo.REPAY_BORROW_FRESHNESS_CHECK), 0);
        }

        RepayBorrowLocalVars memory vars;

        vars.borrowerIndex = accountBorrows[borrower].interestIndex;

        (vars.mathErr, vars.accountBorrows) = borrowBalanceStoredInternal(borrower);
        if (vars.mathErr != MathError.NO_ERROR) {
            return (failOpaque(Error.MATH_ERROR, FailureInfo.REPAY_BORROW_ACCUMULATED_BALANCE_CALCULATION_FAILED, uint64(vars.mathErr)), 0);
        }

        if (repayAmount == type(uint64).max) {
            vars.repayAmount = vars.accountBorrows;
        } else {
            vars.repayAmount = repayAmount;
        }

        vars.actualRepayAmount = doTransferIn(payer, vars.repayAmount);

        (vars.mathErr, vars.accountBorrowsNew) = subUInt(vars.accountBorrows, vars.actualRepayAmount);
        require(vars.mathErr == MathError.NO_ERROR);

        (vars.mathErr, vars.totalBorrowsNew) = subUInt(totalBorrows, vars.actualRepayAmount);
        require(vars.mathErr == MathError.NO_ERROR);

        accountBorrows[borrower].principal = vars.accountBorrowsNew;
        accountBorrows[borrower].interestIndex = borrowIndex;
        totalBorrows = vars.totalBorrowsNew;

        emit RepayBorrow(payer, borrower, vars.actualRepayAmount, vars.accountBorrowsNew, vars.totalBorrowsNew);

        return (uint64(Error.NO_ERROR), vars.actualRepayAmount);
    }

    function liquidateBorrowInternal(
        address borrower,
        uint64 repayAmount,
        address mTokenCollateral
    ) internal nonReentrant returns (uint64, uint64) {
        uint64 error = accrueInterest();
        if (error != uint64(Error.NO_ERROR)) {
            return (fail(Error(error), FailureInfo.LIQUIDATE_ACCRUE_BORROW_INTEREST_FAILED), 0);
        }

        error = MTokenLike(mTokenCollateral).accrueInterest();
        if (error != uint64(Error.NO_ERROR)) {
            return (fail(Error(error), FailureInfo.LIQUIDATE_ACCRUE_COLLATERAL_INTEREST_FAILED), 0);
        }

        return liquidateBorrowFresh(tx.accounts.payer.key, borrower, repayAmount, mTokenCollateral);
    }

    function liquidateBorrowFresh(
        address liquidator,
        address borrower,
        uint64 repayAmount,
        address mTokenCollateral
    ) internal returns (uint64, uint64) {
        uint64 allowed = ComptrollerLike(comptroller).liquidateBorrowAllowed(
            tx.accounts.dataAccount.key,
            tx.accounts.dataAccount.key,
            liquidator,
            borrower,
            repayAmount
        );
        if (allowed != 0) {
            return (failOpaque(Error.COMPTROLLER_REJECTION, FailureInfo.LIQUIDATE_COMPTROLLER_REJECTION, allowed), 0);
        }

        if (accrualBlockTimestamp != getBlockTimestamp()) {
            return (fail(Error.MARKET_NOT_FRESH, FailureInfo.LIQUIDATE_FRESHNESS_CHECK), 0);
        }

        if (MTokenLike(mTokenCollateral).accrualBlockTimestamp() != getBlockTimestamp()) {
            return (fail(Error.MARKET_NOT_FRESH, FailureInfo.LIQUIDATE_COLLATERAL_FRESHNESS_CHECK), 0);
        }

        if (borrower == liquidator) {
            return (fail(Error.INVALID_ACCOUNT_PAIR, FailureInfo.LIQUIDATE_LIQUIDATOR_IS_BORROWER), 0);
        }

        if (repayAmount == 0) {
            return (fail(Error.INVALID_CLOSE_AMOUNT_REQUESTED, FailureInfo.LIQUIDATE_CLOSE_AMOUNT_IS_ZERO), 0);
        }

        if (repayAmount == type(uint64).max) {
            return (fail(Error.INVALID_CLOSE_AMOUNT_REQUESTED, FailureInfo.LIQUIDATE_CLOSE_AMOUNT_IS_UINT_MAX), 0);
        }

        (uint64 repayBorrowError, uint64 actualRepayAmount) = repayBorrowFresh(liquidator, borrower, repayAmount);
        if (repayBorrowError != uint64(Error.NO_ERROR)) {
            return (fail(Error(repayBorrowError), FailureInfo.LIQUIDATE_REPAY_BORROW_FRESH_FAILED), 0);
        }

        (uint64 amountSeizeError, uint64 seizeTokens) = ComptrollerLike(comptroller).liquidateCalculateSeizeTokens(
            tx.accounts.dataAccount.key,
            tx.accounts.dataAccount.key,
            actualRepayAmount
        );
        require(amountSeizeError == uint64(Error.NO_ERROR));

        require(MTokenLike(mTokenCollateral).balanceOf(borrower) >= seizeTokens);

        uint64 seizeError;
        seizeError = seizeInternal(tx.accounts.dataAccount.key, liquidator, borrower, seizeTokens);

        require(seizeError == uint64(Error.NO_ERROR));

        emit LiquidateBorrow(liquidator, borrower, actualRepayAmount, tx.accounts.dataAccount.key, seizeTokens);

        return (uint64(Error.NO_ERROR), actualRepayAmount);
    }

    /// @param liquidator writable=true signer=false
    /// @param borrower writable=true signer=false
    function seize(
        address liquidator,
        address borrower,
        uint64 seizeTokens
    ) external virtual nonReentrant returns (uint64) {
        return seizeInternal(tx.accounts.payer.key, liquidator, borrower, seizeTokens);
    }

    struct SeizeInternalLocalVars {
        MathError mathErr;
        uint64 borrowerTokensNew;
        uint64 liquidatorTokensNew;
        uint64 liquidatorSeizeTokens;
        uint64 protocolSeizeTokens;
        uint64 protocolSeizeAmount;
        uint64 exchangeRateMantissa;
        uint64 totalReservesNew;
        uint64 totalSupplyNew;
    }

    function seizeInternal(
        address seizerToken,
        address liquidator,
        address borrower,
        uint64 seizeTokens
    ) internal returns (uint64) {
        uint64 allowed = ComptrollerLike(comptroller).seizeAllowed(
            tx.accounts.dataAccount.key,
            seizerToken,
            liquidator,
            borrower,
            seizeTokens
        );
        if (allowed != 0) {
            return failOpaque(Error.COMPTROLLER_REJECTION, FailureInfo.LIQUIDATE_SEIZE_COMPTROLLER_REJECTION, allowed);
        }

        if (borrower == liquidator) {
            return fail(Error.INVALID_ACCOUNT_PAIR, FailureInfo.LIQUIDATE_SEIZE_LIQUIDATOR_IS_BORROWER);
        }

        SeizeInternalLocalVars memory vars;

        (vars.mathErr, vars.borrowerTokensNew) = subUInt(accountTokens[borrower], seizeTokens);
        if (vars.mathErr != MathError.NO_ERROR) {
            return failOpaque(Error.MATH_ERROR, FailureInfo.LIQUIDATE_SEIZE_BALANCE_DECREMENT_FAILED, uint64(vars.mathErr));
        }

        vars.protocolSeizeTokens = mul_(seizeTokens, Exp({mantissa: protocolSeizeShareMantissa}));
        vars.liquidatorSeizeTokens = sub_(seizeTokens, vars.protocolSeizeTokens);

        (vars.mathErr, vars.exchangeRateMantissa) = exchangeRateStoredInternal();
        require(vars.mathErr == MathError.NO_ERROR);

        vars.protocolSeizeAmount = mul_ScalarTruncate(Exp({mantissa: vars.exchangeRateMantissa}), vars.protocolSeizeTokens);

        vars.totalReservesNew = add_(totalReserves, vars.protocolSeizeAmount);
        vars.totalSupplyNew = sub_(totalSupply, vars.protocolSeizeTokens);

        (vars.mathErr, vars.liquidatorTokensNew) = addUInt(accountTokens[liquidator], vars.liquidatorSeizeTokens);
        if (vars.mathErr != MathError.NO_ERROR) {
            return failOpaque(Error.MATH_ERROR, FailureInfo.LIQUIDATE_SEIZE_BALANCE_INCREMENT_FAILED, uint64(vars.mathErr));
        }

        totalReserves = vars.totalReservesNew;
        totalSupply = vars.totalSupplyNew;
        accountTokens[borrower] = vars.borrowerTokensNew;
        accountTokens[liquidator] = vars.liquidatorTokensNew;

        emit Transfer(borrower, liquidator, vars.liquidatorSeizeTokens);
        emit Transfer(borrower, tx.accounts.dataAccount.key, vars.protocolSeizeTokens);
        emit ReservesAdded(tx.accounts.dataAccount.key, vars.protocolSeizeAmount, vars.totalReservesNew);

        return uint64(Error.NO_ERROR);
    }

    /// @param newPendingAdmin writable=true signer=false
    function _setPendingAdmin(
        address newPendingAdmin
    ) external virtual returns (uint64) {
        if (tx.accounts.payer.key != admin) {
            return fail(Error.UNAUTHORIZED, FailureInfo.SET_PENDING_ADMIN_OWNER_CHECK);
        }

        address oldPendingAdmin = pendingAdmin;
        pendingAdmin = newPendingAdmin;

        emit NewPendingAdmin(oldPendingAdmin, pendingAdmin);

        return uint64(Error.NO_ERROR);
    }

    function _acceptAdmin() external virtual returns (uint64) {
        if (tx.accounts.payer.key != pendingAdmin || tx.accounts.payer.key == address(0)) {
            return fail(Error.UNAUTHORIZED, FailureInfo.ACCEPT_ADMIN_PENDING_ADMIN_CHECK);
        }

        address oldAdmin = admin;
        address oldPendingAdmin = pendingAdmin;

        admin = pendingAdmin;
        pendingAdmin = address(0);

        emit NewAdmin(oldAdmin, admin);
        emit NewPendingAdmin(oldPendingAdmin, pendingAdmin);

        return uint64(Error.NO_ERROR);
    }

    function _setComptroller(address newComptroller) public virtual returns (uint64) {
        if (tx.accounts.payer.key != admin) {
            return fail(Error.UNAUTHORIZED, FailureInfo.SET_COMPTROLLER_OWNER_CHECK);
        }

        address oldComptroller = comptroller;
        require(ComptrollerLike(newComptroller).isComptroller());

        comptroller = newComptroller;

        emit NewComptroller(oldComptroller, newComptroller);

        return uint64(Error.NO_ERROR);
    }

    function _setReserveFactor(
        uint64 newReserveFactorMantissa
    ) external virtual nonReentrant returns (uint64) {
        uint64 error = accrueInterest();
        if (error != uint64(Error.NO_ERROR)) {
            return fail(Error(error), FailureInfo.SET_RESERVE_FACTOR_ACCRUE_INTEREST_FAILED);
        }
        return _setReserveFactorFresh(newReserveFactorMantissa);
    }

    function _setReserveFactorFresh(uint64 newReserveFactorMantissa) internal returns (uint64) {
        if (tx.accounts.payer.key != admin) {
            return fail(Error.UNAUTHORIZED, FailureInfo.SET_RESERVE_FACTOR_ADMIN_CHECK);
        }

        if (accrualBlockTimestamp != getBlockTimestamp()) {
            return fail(Error.MARKET_NOT_FRESH, FailureInfo.SET_RESERVE_FACTOR_FRESH_CHECK);
        }

        if (newReserveFactorMantissa > reserveFactorMaxMantissa) {
            return fail(Error.BAD_INPUT, FailureInfo.SET_RESERVE_FACTOR_BOUNDS_CHECK);
        }

        uint64 oldReserveFactorMantissa = reserveFactorMantissa;
        reserveFactorMantissa = newReserveFactorMantissa;

        emit NewReserveFactor(oldReserveFactorMantissa, newReserveFactorMantissa);

        return uint64(Error.NO_ERROR);
    }

    function _addReservesInternal(uint64 addAmount) internal nonReentrant returns (uint64) {
        uint64 error = accrueInterest();
        if (error != uint64(Error.NO_ERROR)) {
            return fail(Error(error), FailureInfo.ADD_RESERVES_ACCRUE_INTEREST_FAILED);
        }

        (error, ) = _addReservesFresh(addAmount);
        return error;
    }

    function _addReservesFresh(uint64 addAmount) internal returns (uint64, uint64) {
        uint64 totalReservesNew;
        uint64 actualAddAmount;

        if (accrualBlockTimestamp != getBlockTimestamp()) {
            return (fail(Error.MARKET_NOT_FRESH, FailureInfo.ADD_RESERVES_FRESH_CHECK), actualAddAmount);
        }

        actualAddAmount = doTransferIn(tx.accounts.payer.key, addAmount);

        totalReservesNew = totalReserves + actualAddAmount;

        require(totalReservesNew >= totalReserves);

        totalReserves = totalReservesNew;

        emit ReservesAdded(tx.accounts.payer.key, actualAddAmount, totalReservesNew);

        return (uint64(Error.NO_ERROR), actualAddAmount);
    }

    function _reduceReserves(
        uint64 reduceAmount
    ) external virtual nonReentrant returns (uint64) {
        uint64 error = accrueInterest();
        if (error != uint64(Error.NO_ERROR)) {
            return fail(Error(error), FailureInfo.REDUCE_RESERVES_ACCRUE_INTEREST_FAILED);
        }
        return _reduceReservesFresh(reduceAmount);
    }

    function _reduceReservesFresh(uint64 reduceAmount) internal returns (uint64) {
        uint64 totalReservesNew;

        if (tx.accounts.payer.key != admin) {
            return fail(Error.UNAUTHORIZED, FailureInfo.REDUCE_RESERVES_ADMIN_CHECK);
        }

        if (accrualBlockTimestamp != getBlockTimestamp()) {
            return fail(Error.MARKET_NOT_FRESH, FailureInfo.REDUCE_RESERVES_FRESH_CHECK);
        }

        if (getCashPrior() < reduceAmount) {
            return fail(Error.TOKEN_INSUFFICIENT_CASH, FailureInfo.REDUCE_RESERVES_CASH_NOT_AVAILABLE);
        }

        if (reduceAmount > totalReserves) {
            return fail(Error.BAD_INPUT, FailureInfo.REDUCE_RESERVES_VALIDATION);
        }

        totalReservesNew = totalReserves - reduceAmount;
        require(totalReservesNew <= totalReserves);

        totalReserves = totalReservesNew;

        doTransferOut(admin, reduceAmount);

        emit ReservesReduced(admin, reduceAmount, totalReservesNew);

        return uint64(Error.NO_ERROR);
    }

    function _setInterestRateModel(address newInterestRateModel) public virtual returns (uint64) {
        uint64 error = accrueInterest();
        if (error != uint64(Error.NO_ERROR)) {
            return fail(Error(error), FailureInfo.SET_INTEREST_RATE_MODEL_ACCRUE_INTEREST_FAILED);
        }
        return _setInterestRateModelFresh(newInterestRateModel);
    }

    function _setInterestRateModelFresh(address newInterestRateModel) internal returns (uint64) {
        address oldInterestRateModel;

        if (tx.accounts.payer.key != admin) {
            return fail(Error.UNAUTHORIZED, FailureInfo.SET_INTEREST_RATE_MODEL_OWNER_CHECK);
        }

        if (accrualBlockTimestamp != getBlockTimestamp()) {
            return fail(Error.MARKET_NOT_FRESH, FailureInfo.SET_INTEREST_RATE_MODEL_FRESH_CHECK);
        }

        oldInterestRateModel = interestRateModel;

        require(InterestRateModelLike(newInterestRateModel).isInterestRateModel());

        interestRateModel = newInterestRateModel;

        emit NewMarketInterestRateModel(oldInterestRateModel, newInterestRateModel);

        return uint64(Error.NO_ERROR);
    }

    function _setProtocolSeizeShare(
        uint64 newProtocolSeizeShareMantissa
    ) external virtual nonReentrant returns (uint64) {
        uint64 error = accrueInterest();
        if (error != uint64(Error.NO_ERROR)) {
            return fail(Error(error), FailureInfo.SET_PROTOCOL_SEIZE_SHARE_ACCRUE_INTEREST_FAILED);
        }
        return _setProtocolSeizeShareFresh(newProtocolSeizeShareMantissa);
    }

    function _setProtocolSeizeShareFresh(uint64 newProtocolSeizeShareMantissa) internal returns (uint64) {
        uint64 oldProtocolSeizeShareMantissa;

        if (tx.accounts.payer.key != admin) {
            return fail(Error.UNAUTHORIZED, FailureInfo.SET_PROTOCOL_SEIZE_SHARE_OWNER_CHECK);
        }

        if (accrualBlockTimestamp != getBlockTimestamp()) {
            return fail(Error.MARKET_NOT_FRESH, FailureInfo.SET_PROTOCOL_SEIZE_SHARE_FRESH_CHECK);
        }

        oldProtocolSeizeShareMantissa = protocolSeizeShareMantissa;

        protocolSeizeShareMantissa = newProtocolSeizeShareMantissa;

        emit NewProtocolSeizeShare(oldProtocolSeizeShareMantissa, newProtocolSeizeShareMantissa);

        return uint64(Error.NO_ERROR);
    }

    function getCashPrior() internal view virtual returns (uint64);

    function doTransferIn(address from, uint64 amount) internal virtual returns (uint64);

    function doTransferOut(address to, uint64 amount) internal virtual;

    modifier nonReentrant() {
        require(_notEntered);
        _notEntered = false;
        _;
        _notEntered = true;
    }
}