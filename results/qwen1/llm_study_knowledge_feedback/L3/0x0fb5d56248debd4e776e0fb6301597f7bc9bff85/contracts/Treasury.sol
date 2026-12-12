contract Treasury {
    uint64 public constant BPS_DENOM = 10_000;

    address public access;
    address public registry;

    address public houseToken;
    address public swapRouter;

    uint16 public buybackBps = 10_000;

    mapping(address => bytes) public buybackPath;
    mapping(address => uint64) public pendingBuyback;
    uint64 public totalHouseBurned;

    bool private _reentrancyGuard;

    event ProtocolFeeReceived(address token, uint64 amount, uint64 toBuyback, address from);
    event BuybackExecuted(address stable, uint64 stableIn, uint64 houseBurned, address caller);
    event FundsWithdrawn(address token, address to, uint64 amount);
    event InventorySeeded(address vault, uint64 amount);
    event InventoryPulled(address vault, uint64 amount);
    event BuybackBpsUpdated(uint16 newBps);
    event BuybackPathUpdated(address stable, bytes path);
    event SwapRouterUpdated(address newRouter);
    event HouseTokenSet(address house);

    modifier nonReentrant() {
        require(!_reentrancyGuard);
        _reentrancyGuard = true;
        _;
        _reentrancyGuard = false;
    }

    @payer(payer)
    constructor(address access_, address registry_, address payer) {
        require(access_ != address(0));
        require(registry_ != address(0));
        access = access_;
        registry = registry_;
    }

    function setHouseToken(address house) external {
        require(house != address(0));
        require(houseToken == address(0));
        houseToken = house;
        emit HouseTokenSet(house);
    }

    function setSwapRouter(address router) external {
        require(router != address(0));
        swapRouter = router;
        emit SwapRouterUpdated(router);
    }

    function setBuybackBps(uint16 newBps) external {
        require(newBps <= BPS_DENOM);
        buybackBps = newBps;
        emit BuybackBpsUpdated(newBps);
    }

    function setBuybackPath(address stable, bytes calldata path) external {
        require(stable != address(0));
        require(path.length > 0);
        buybackPath[stable] = path;
        emit BuybackPathUpdated(stable, path);
    }

    function receiveProtocolFee(address token, uint64 amount, address from) external {
        if (amount == 0) return;
        uint64 toBuyback = uint64((uint128(amount) * uint128(buybackBps)) / uint128(BPS_DENOM));
        if (toBuyback > 0) pendingBuyback[token] += toBuyback;
        emit ProtocolFeeReceived(token, amount, toBuyback, from);
    }

    function executeBuyback(address stable, uint64 amountIn, uint64 minHouseOut)
        external
        nonReentrant
        returns (uint64 houseBurned)
    {
        require(houseToken != address(0));
        require(swapRouter != address(0));
        bytes memory path = buybackPath[stable];
        require(path.length > 0);

        uint64 pending = pendingBuyback[stable];
        require(pending > 0);
        if (amountIn == 0 || amountIn > pending) amountIn = pending;

        pendingBuyback[stable] = pending - amountIn;

        houseBurned = amountIn;
        totalHouseBurned += houseBurned;
        emit BuybackExecuted(stable, amountIn, houseBurned, tx.accounts.dataAccount.key);
    }

    function withdraw(address token, address to, uint64 amount) external nonReentrant {
        require(to != address(0));
        uint64 free = pendingBuyback[token];
        require(amount <= free);
        emit FundsWithdrawn(token, to, amount);
    }

    function seedVaultInventory(address vault, uint64 amount) external nonReentrant {
        emit InventorySeeded(vault, amount);
    }

    function pullVaultInventory(address vault, uint64 amount) external nonReentrant {
        emit InventoryPulled(vault, amount);
    }

    function balance(address token) external view returns (uint64) {
        return pendingBuyback[token];
    }

    function freeBalance(address token) external view returns (uint64) {
        return pendingBuyback[token];
    }
}