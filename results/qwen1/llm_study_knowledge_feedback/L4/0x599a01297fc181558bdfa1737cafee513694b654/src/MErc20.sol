import "./MToken.sol";

@program_id("MErc20Program11111111111111111111111111111111")
contract MErc20 is MToken {

    function initialize(
        address underlying_,
        ComptrollerInterface comptroller_,
        InterestRateModel interestRateModel_,
        uint64 initialExchangeRateMantissa_,
        string name_,
        string symbol_,
        uint8 decimals_
    ) public {
        super.initialize(
            comptroller_,
            interestRateModel_,
            initialExchangeRateMantissa_,
            name_,
            symbol_,
            decimals_
        );

        underlying = underlying_;
    }

    @account(readable)
    function mint(uint64 mintAmount) external override returns (uint64) {
        uint64 err = mintInternal(mintAmount);
        return err;
    }

    @account(readable)
    function mintWithPermit(
        uint64 mintAmount,
        uint64 deadline,
        uint8 v,
        bytes32 r,
        bytes32 s
    ) external override returns (uint64) {
        uint64 err = mintInternal(mintAmount);
        return err;
    }

    @account(readable)
    function redeem(uint64 redeemTokens) external override returns (uint64) {
        return redeemInternal(redeemTokens);
    }

    @account(readable)
    function redeemUnderlying(
        uint64 redeemAmount
    ) external override returns (uint64) {
        return redeemUnderlyingInternal(redeemAmount);
    }

    @account(readable)
    function borrow(uint64 borrowAmount) external override returns (uint64) {
        return borrowInternal(borrowAmount);
    }

    @account(readable)
    function repayBorrow(uint64 repayAmount) external override returns (uint64) {
        uint64 err = repayBorrowInternal(repayAmount);
        return err;
    }

    @account(readable)
    function repayBorrowBehalf(
        address borrower,
        uint64 repayAmount
    ) external override returns (uint64) {
        uint64 err = repayBorrowBehalfInternal(borrower, repayAmount);
        return err;
    }

    @account(readable)
    function liquidateBorrow(
        address borrower,
        uint64 repayAmount,
        address mTokenCollateral
    ) external override returns (uint64) {
        uint64 err = liquidateBorrowInternal(
            borrower,
            repayAmount,
            mTokenCollateral
        );
        return err;
    }

    @account(signer, writable)
    function sweepToken(address token) external override {
        require(
            tx.accounts[0].key == admin,
            "only admin"
        );
        require(
            token != underlying,
            "cannot sweep underlying"
        );
    }

    @account(readable)
    function _addReserves(uint64 addAmount) external override returns (uint64) {
        return _addReservesInternal(addAmount);
    }

    function getCashPrior() internal view virtual override returns (uint64) {
        return 0;
    }

    function doTransferIn(
        address from,
        uint64 amount
    ) internal virtual override returns (uint64) {
        return amount;
    }

    function doTransferOut(
        address to,
        uint64 amount
    ) internal virtual override {
    }
}