import 'solana';

@program_id("LedgerD1str1but1onVau1t111111111111111111111")
contract LedgerDistributionVault {
    uint8 internal constant XAUT_DECIMALS = 6;
    uint8 internal constant SHARE_DECIMALS = 18;

    address xaut;

    address admin;
    address distributor;
    bool paused;
    address shareToken;
    address router;
    address navOracle;

    event Deposited(address account, uint64 reqId, uint64 xautIn);
    event PaidOut(
        address distributor,
        uint64 reqId,
        address recipient,
        uint64 xautOut
    );
    event PaidOutXaue(
        address distributor,
        uint64 reqId,
        address recipient,
        uint64 xaueOut
    );
    event XaueMinted(
        address distributor,
        uint64 reqId,
        uint64 xautIn,
        uint64 xaueMinted
    );
    event AdminTransferred(address previousAdmin, address newAdmin);
    event DistributorUpdated(address distributor);
    event XautTokenUpdated(address xaut);
    event ShareTokenUpdated(address shareToken);
    event RoutingUpdated(address router, address shareToken);
    event NavOracleUpdated(address navOracle);
    event Paused(address account);
    event Unpaused(address account);
    event RescueToken(address token, address to, uint64 amount);
    event Upgraded(address implementation);

    @payer(payer)
    @space(256)
    constructor(address xaut_, address shareToken_, address router_, address navOracle_, address distributor_, address admin_) {
        require(xaut_ != address(0));
        require(distributor_ != address(0));
        require(admin_ != address(0));

        xaut = xaut_;
        if (shareToken_ != address(0)) {
            shareToken = shareToken_;
            emit ShareTokenUpdated(shareToken_);
        }
        if (router_ != address(0)) {
            router = router_;
            emit RoutingUpdated(router_, shareToken_);
        }
        if (navOracle_ != address(0)) {
            navOracle = navOracle_;
            emit NavOracleUpdated(navOracle_);
        }
        distributor = distributor_;
        admin = admin_;

        emit XautTokenUpdated(xaut_);
        emit DistributorUpdated(distributor_);
    }

    function quoteXaueForXautIn(uint64 xautIn) public view returns (uint64 xaueOut) {
        return xautIn;
    }

    function quoteXautForXaueOut(uint64 xaueOut) public view returns (uint64 xautIn) {
        return xaueOut;
    }

    @mutableSigner(signer)
    function deposit(uint64 reqId, uint64 xautAmount) external {
        require(!paused);
        require(xautAmount > 0);
        emit Deposited(tx.accounts.signer.key, reqId, xautAmount);
    }

    @mutableSigner(signer)
    function mintXaue(uint64 reqId, uint64 xautAmount) external returns (uint64 xaueMinted) {
        require(!paused);
        require(tx.accounts.signer.key == distributor);
        xaueMinted = _mintXaueViaRouter(xautAmount);
        emit XaueMinted(tx.accounts.signer.key, reqId, xautAmount, xaueMinted);
    }

    @mutableSigner(signer)
    function payout(uint64 reqId, address recipient, uint64 xautOut) external {
        require(!paused);
        require(tx.accounts.signer.key == distributor);
        require(recipient != address(0));
        require(xautOut > 0);
        emit PaidOut(tx.accounts.signer.key, reqId, recipient, xautOut);
    }

    @mutableSigner(signer)
    function payoutXaue(uint64 reqId, address recipient, uint64 xaueOut) external {
        require(!paused);
        require(tx.accounts.signer.key == distributor);
        require(recipient != address(0));
        require(xaueOut > 0);
        require(shareToken != address(0));
        emit PaidOutXaue(tx.accounts.signer.key, reqId, recipient, xaueOut);
    }

    @mutableSigner(signer)
    function setAdmin(address newAdmin) external {
        require(tx.accounts.signer.key == admin);
        require(newAdmin != address(0));
        emit AdminTransferred(admin, newAdmin);
        admin = newAdmin;
    }

    @mutableSigner(signer)
    function setDistributor(address newDistributor) external {
        require(tx.accounts.signer.key == admin);
        require(newDistributor != address(0));
        distributor = newDistributor;
        emit DistributorUpdated(newDistributor);
    }

    @mutableSigner(signer)
    function setXautToken(address xaut_) external {
        require(tx.accounts.signer.key == admin);
        require(xaut_ != address(0));
        xaut = xaut_;
        emit XautTokenUpdated(xaut_);
    }

    @mutableSigner(signer)
    function setShareToken(address shareToken_) external {
        require(tx.accounts.signer.key == admin);
        require(shareToken_ != address(0));
        shareToken = shareToken_;
        emit ShareTokenUpdated(shareToken_);
    }

    @mutableSigner(signer)
    function setRouting(address router_, address shareToken_, address navOracle_) external {
        require(tx.accounts.signer.key == admin);
        require(router_ != address(0));
        require(shareToken_ != address(0));
        require(navOracle_ != address(0));
        router = router_;
        shareToken = shareToken_;
        navOracle = navOracle_;
        emit RoutingUpdated(router_, shareToken_);
        emit NavOracleUpdated(navOracle_);
    }

    @mutableSigner(signer)
    function pause() external {
        require(tx.accounts.signer.key == admin);
        paused = true;
        emit Paused(tx.accounts.signer.key);
    }

    @mutableSigner(signer)
    function unpause() external {
        require(tx.accounts.signer.key == admin);
        paused = false;
        emit Unpaused(tx.accounts.signer.key);
    }

    @mutableSigner(signer)
    function rescueERC20(address token, address to, uint64 amount) external {
        require(tx.accounts.signer.key == admin);
        require(to != address(0));
        require(!(token == xaut || token == shareToken) || paused);
        emit RescueToken(token, to, amount);
    }

    function _mintXaueViaRouter(uint64 xautAmount) internal returns (uint64 shareMinted) {
        require(xautAmount > 0);
        require(router != address(0));
        shareMinted = xautAmount;
    }
}