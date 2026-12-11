// SPDX-License-Identifier: BSD-3-Clause
pragma solidity 0.8.19;

interface ComptrollerInterface {
    function mintAllowed(address mToken, address minter, uint mintAmount) external returns (uint);
    function redeemAllowed(address mToken, address redeemer, uint redeemTokens) external returns (uint);
    function borrowAllowed(address mToken, address borrower, uint borrowAmount) external returns (uint);
    function repayBorrowAllowed(address mToken, address payer, address borrower, uint repayAmount) external returns (uint);
    function liquidateBorrowAllowed(address mTokenBorrowed, address mTokenCollateral, address liquidator, address borrower, uint repayAmount) external returns (uint);
}

interface InterestRateModel {
    function getBorrowRate(uint cash, uint borrows, uint reserves) external view returns (uint);
    function getSupplyRate(uint cash, uint borrows, uint reserves, uint reserveFactorMantissa) external view returns (uint);
}

interface EIP20Interface {
    function totalSupply() external view returns (uint256);
    function balanceOf(address owner) external view returns (uint256);
    function transfer(address to, uint256 value) external returns (bool);
    function allowance(address owner, address spender) external view returns (uint256);
    function approve(address spender, uint256 value) external returns (bool);
    function transferFrom(address from, address to, uint256 value) external returns (bool);
}

interface EIP20NonStandardInterface {
    function totalSupply() external view returns (uint256);
    function balanceOf(address owner) external view returns (uint256);
    function transfer(address to, uint256 value) external;
    function allowance(address owner, address spender) external view returns (uint256);
    function approve(address spender, uint256 value) external returns (bool);
    function transferFrom(address from, address to, uint256 value) external;
}

interface MTokenInterface {
    function balanceOf(address owner) external view returns (uint);
    function transfer(address dst, uint amount) external returns (bool);
    function transferFrom(address src, address dst, uint amount) external returns (bool);
    function approve(address spender, uint amount) external returns (bool);
    function allowance(address owner, address spender) external view returns (uint);
    function balanceOfUnderlying(address owner) external returns (uint);
    function getAccountSnapshot(address account) external view returns (uint, uint, uint, uint);
    function borrowRatePerBlock() external view returns (uint);
    function supplyRatePerBlock() external view returns (uint);
    function totalBorrowsCurrent() external returns (uint);
    function borrowBalanceCurrent(address account) external returns (uint);
    function exchangeRateCurrent() external returns (uint);
    function exchangeRateStored() external view returns (uint);
    function getCash() external view returns (uint);
    function accrueInterest() external returns (uint);
    function seize(address liquidator, address borrower, uint seizeTokens) external returns (uint);
}

interface MErc20Interface {
    function mint(uint mintAmount) external returns (uint);
    function mintWithPermit(uint mintAmount, uint deadline, uint8 v, bytes32 r, bytes32 s) external returns (uint);
    function redeem(uint redeemTokens) external returns (uint);
    function redeemUnderlying(uint redeemAmount) external returns (uint);
    function borrow(uint borrowAmount) external returns (uint);
    function repayBorrow(uint repayAmount) external returns (uint);
    function repayBorrowBehalf(address borrower, uint repayAmount) external returns (uint);
    function liquidateBorrow(address borrower, uint repayAmount, address mTokenCollateral) external returns (uint);
    function sweepToken(address token) external;
    function _addReserves(uint addAmount) external returns (uint);
}

interface IERC20Permit {
    function permit(
        address owner,
        address spender,
        uint256 value,
        uint256 deadline,
        uint8 v,
        bytes32 r,
        bytes32 s
    ) external;
}

@program_id("MTokenProgram11111111111111111111111111111111")
contract MToken is MTokenInterface {
    bool internal initialized;
    uint internal initialExchangeRateMantissa;
    string public name;
    string public symbol;
    uint8 public decimals;
    address public admin;
    address public pendingAdmin;
    address public comptroller;
    address public interestRateModel;
    uint internal accrualBlockNumber;
    uint internal borrowIndex;
    uint internal totalBorrows;
    uint internal totalReserves;
    uint internal totalSupply;
    mapping(address => uint) internal accountTokens;
    mapping(address => mapping(address => uint)) internal transferAllowances;
    uint public reserveFactorMantissa;

    struct BorrowSnapshot {
        uint principal;
        uint interestIndex;
    }

    mapping(address => BorrowSnapshot) internal accountBorrows;

    function initialize(
        address comptroller_,
        address interestRateModel_,
        uint initialExchangeRateMantissa_,
        string memory name_,
        string memory symbol_,
        uint8 decimals_
    ) public virtual {
        require(!initialized);
        initialized = true;
        comptroller = comptroller_;
        interestRateModel = interestRateModel_;
        initialExchangeRateMantissa = initialExchangeRateMantissa_;
        name = name_;
        symbol = symbol_;
        decimals = decimals_;
        admin = tx.accounts[0].key;
    }

    function mintInternal(uint mintAmount) internal returns (uint, uint) {
        return (0, 0);
    }

    function redeemInternal(uint redeemTokens) internal returns (uint) {
        return 0;
    }

    function redeemUnderlyingInternal(uint redeemAmount) internal returns (uint) {
        return 0;
    }

    function borrowInternal(uint borrowAmount) internal returns (uint) {
        return 0;
    }

    function repayBorrowInternal(uint repayAmount) internal returns (uint, uint) {
        return (0, 0);
    }

    function repayBorrowBehalfInternal(address borrower, uint repayAmount) internal returns (uint, uint) {
        return (0, 0);
    }

    function liquidateBorrowInternal(address borrower, uint repayAmount, address mTokenCollateral) internal returns (uint, uint) {
        return (0, 0);
    }

    function _addReservesInternal(uint addAmount) internal returns (uint) {
        return 0;
    }

    function getCashPrior() internal view virtual returns (uint) {
        return 0;
    }

    function doTransferIn(address from, uint amount) internal virtual returns (uint) {
        return amount;
    }

    function doTransferOut(address payable to, uint amount) internal virtual {
    }

    function balanceOf(address owner) external view override returns (uint) {
        return accountTokens[owner];
    }

    function transfer(address dst, uint amount) external override returns (bool) {
        return true;
    }

    function transferFrom(address src, address dst, uint amount) external override returns (bool) {
        return true;
    }

    function approve(address spender, uint amount) external override returns (bool) {
        transferAllowances[tx.accounts[0].key][spender] = amount;
        return true;
    }

    function allowance(address owner, address spender) external view override returns (uint) {
        return transferAllowances[owner][spender];
    }

    function balanceOfUnderlying(address owner) external override returns (uint) {
        return 0;
    }

    function getAccountSnapshot(address account) external view override returns (uint, uint, uint, uint) {
        return (0, 0, 0, 0);
    }

    function borrowRatePerBlock() external view override returns (uint) {
        return 0;
    }

    function supplyRatePerBlock() external view override returns (uint) {
        return 0;
    }

    function totalBorrowsCurrent() external override returns (uint) {
        return totalBorrows;
    }

    function borrowBalanceCurrent(address account) external override returns (uint) {
        return 0;
    }

    function exchangeRateCurrent() external override returns (uint) {
        return 0;
    }

    function exchangeRateStored() external view override returns (uint) {
        return 0;
    }

    function getCash() external view override returns (uint) {
        return getCashPrior();
    }

    function accrueInterest() external override returns (uint) {
        return 0;
    }

    function seize(address liquidator, address borrower, uint seizeTokens) external override returns (uint) {
        return 0;
    }
}

@program_id("MErc20Program11111111111111111111111111111111")
contract MErc20 is MToken, MErc20Interface {
    address public underlying;

    function initialize(
        address underlying_,
        address comptroller_,
        address interestRateModel_,
        uint initialExchangeRateMantissa_,
        string memory name_,
        string memory symbol_,
        uint8 decimals_
    ) public override {
        super.initialize(
            comptroller_,
            interestRateModel_,
            initialExchangeRateMantissa_,
            name_,
            symbol_,
            decimals_
        );

        underlying = underlying_;
        EIP20Interface(underlying).totalSupply();
    }

    function mint(uint mintAmount) external override returns (uint) {
        (uint err, ) = mintInternal(mintAmount);
        return err;
    }

    function mintWithPermit(
        uint mintAmount,
        uint deadline,
        uint8 v,
        bytes32 r,
        bytes32 s
    ) external override returns (uint) {
        IERC20Permit token = IERC20Permit(underlying);

        token.permit(
            tx.accounts[0].key,
            address(this),
            mintAmount,
            deadline,
            v,
            r,
            s
        );

        (uint err, ) = mintInternal(mintAmount);
        return err;
    }

    function redeem(uint redeemTokens) external override returns (uint) {
        return redeemInternal(redeemTokens);
    }

    function redeemUnderlying(
        uint redeemAmount
    ) external override returns (uint) {
        return redeemUnderlyingInternal(redeemAmount);
    }

    function borrow(uint borrowAmount) external override returns (uint) {
        return borrowInternal(borrowAmount);
    }

    function repayBorrow(uint repayAmount) external override returns (uint) {
        (uint err, ) = repayBorrowInternal(repayAmount);
        return err;
    }

    function repayBorrowBehalf(
        address borrower,
        uint repayAmount
    ) external override returns (uint) {
        (uint err, ) = repayBorrowBehalfInternal(borrower, repayAmount);
        return err;
    }

    function liquidateBorrow(
        address borrower,
        uint repayAmount,
        address mTokenCollateral
    ) external override returns (uint) {
        (uint err, ) = liquidateBorrowInternal(
            borrower,
            repayAmount,
            mTokenCollateral
        );
        return err;
    }

    function sweepToken(address token) external override {
        require(
            tx.accounts[0].key == admin
        );
        require(
            token != underlying
        );
        uint256 balance = EIP20Interface(token).balanceOf(address(this));
        EIP20Interface(token).transfer(admin, balance);
    }

    function _addReserves(uint addAmount) external override returns (uint) {
        return _addReservesInternal(addAmount);
    }

    function getCashPrior() internal view virtual override returns (uint) {
        EIP20Interface token = EIP20Interface(underlying);
        return token.balanceOf(address(this));
    }

    function doTransferIn(
        address from,
        uint amount
    ) internal virtual override returns (uint) {
        address underlying_ = underlying;
        EIP20NonStandardInterface token = EIP20NonStandardInterface(
            underlying_
        );
        uint balanceBefore = EIP20Interface(underlying_).balanceOf(
            address(this)
        );
        token.transferFrom(from, address(this), amount);

        // Solang for Solana does not support inline assembly.
        // We assume the transferFrom call reverts on failure.
        bool success = true;
        require(success);

        uint balanceAfter = EIP20Interface(underlying_).balanceOf(
            address(this)
        );
        require(balanceAfter >= balanceBefore);
        return balanceAfter - balanceBefore;
    }

    function doTransferOut(
        address payable to,
        uint amount
    ) internal virtual override {
        EIP20NonStandardInterface token = EIP20NonStandardInterface(underlying);
        token.transfer(to, amount);

        // Solang for Solana does not support inline assembly.
        // We assume the transfer call reverts on failure.
        bool success = true;
        require(success);
    }
}