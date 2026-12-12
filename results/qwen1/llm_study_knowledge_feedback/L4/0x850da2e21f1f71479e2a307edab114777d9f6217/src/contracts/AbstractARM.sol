import 'solana';

interface IERC20 {
    function totalSupply() external view returns (uint64);
    function balanceOf(address account) external view returns (uint64);
    function transfer(address to, uint64 amount) external returns (bool);
    function allowance(address ownerAddr, address spender) external view returns (uint64);
    function approve(address spender, uint64 amount) external returns (bool);
    function transferFrom(address from, address to, uint64 amount) external returns (bool);
    function decimals() external view returns (uint8);
}

interface IERC4626 {
    function asset() external view returns (address);
    function totalAssets() external view returns (uint64);
    function convertToShares(uint64 assets) external view returns (uint64);
    function convertToAssets(uint64 shares) external view returns (uint64);
    function maxDeposit(address receiver) external view returns (uint64);
    function previewDeposit(uint64 assets) external view returns (uint64);
    function deposit(uint64 assets, address receiver) external returns (uint64);
    function maxMint(address receiver) external view returns (uint64);
    function previewMint(uint64 shares) external view returns (uint64);
    function mint(uint64 shares, address receiver) external returns (uint64);
    function maxWithdraw(address ownerAddr) external view returns (uint64);
    function previewWithdraw(uint64 assets) external view returns (uint64);
    function withdraw(uint64 assets, address receiver, address ownerAddr) external returns (uint64);
    function maxRedeem(address ownerAddr) external view returns (uint64);
    function previewRedeem(uint64 shares) external view returns (uint64);
    function redeem(uint64 shares, address receiver, address ownerAddr) external returns (uint64);
    function balanceOf(address account) external view returns (uint64);
}

interface ICapManager {
    function postDepositHook(address receiver, uint64 assets) external;
}

@program_id("AbstractARM111111111111111111111111111111111")
abstract contract AbstractARM {
    uint64 public constant MAX_CROSS_PRICE_DEVIATION = 20000;
    uint64 public constant PRICE_SCALE = 1000000;
    uint64 internal constant MIN_TOTAL_SUPPLY = 1000000000000;
    address internal constant DEAD_ACCOUNT = address"11111111111111111111111111111111";
    uint64 public constant FEE_SCALE = 10000;

    uint64 public minSharesToRedeem;
    int64 public allocateThreshold;
    address public liquidityAsset;
    address public baseAsset;
    address public token0;
    address public token1;
    uint64 public claimDelay;

    uint64 public traderate0;
    uint64 public traderate1;
    uint64 public crossPrice;

    uint128 public withdrawsQueued;
    uint128 public withdrawsClaimed;
    uint64 public nextWithdrawalIndex;

    struct WithdrawalRequest {
        address withdrawer;
        bool claimed;
        uint40 claimTimestamp;
        uint128 assets;
        uint128 queued;
        uint128 shares;
    }

    mapping(uint64 => WithdrawalRequest) public withdrawalRequests;

    uint16 public fee;
    int128 public lastAvailableAssets;
    address public feeCollector;
    address public capManager;

    address public activeMarket;
    mapping(address => bool) public supportedMarkets;
    uint64 public armBuffer;

    bool public paused;

    string private _name;
    string private _symbol;
    uint64 private _totalSupply;
    mapping(address => uint64) private _balances;
    mapping(address => mapping(address => uint64)) private _allowances;
    address private _owner;
    address private _operator;

    event TraderateChanged(uint64 traderate0, uint64 traderate1);
    event CrossPriceUpdated(uint64 crossPrice);
    event Deposit(address ownerAddr, uint64 assets, uint64 shares);
    event RedeemRequested(address withdrawer, uint64 requestId, uint64 assets, uint128 queued, uint40 claimTimestamp);
    event RedeemClaimed(address withdrawer, uint64 requestId, uint64 assets);
    event FeeCollected(address feeCollectorAddr, uint64 feeAmount);
    event FeeUpdated(uint64 feeAmount);
    event FeeCollectorUpdated(address newFeeCollector);
    event CapManagerUpdated(address capManagerAddr);
    event ActiveMarketUpdated(address market);
    event MarketAdded(address market);
    event MarketRemoved(address market);
    event ARMBufferUpdated(uint64 armBufferVal);
    event Allocated(address market, int64 targetLiquidityDelta, int64 actualLiquidityDelta);
    event Paused(address account);
    event Unpaused(address account);
    event Transfer(address from, address to, uint64 value);
    event Approval(address ownerAddr, address spender, uint64 value);

    modifier onlyOwner() {
        require(tx.accounts.feePayer.key == _owner, "not owner");
        _;
    }

    modifier onlyOperatorOrOwner() {
        require(tx.accounts.feePayer.key == _owner || tx.accounts.feePayer.key == _operator, "not authorized");
        _;
    }

    modifier whenNotPaused() {
        require(!paused, "paused");
        _;
    }

    @payer(payer)
    @space(4096)
    constructor(
        @signer @mutableAccount address payer,
        @mutableAccount address dataAccount,
        address _token0,
        address _token1,
        address _liquidityAsset,
        uint64 _claimDelay,
        uint64 _minSharesToRedeem,
        int64 _allocateThreshold
    ) {
        token0 = _token0;
        token1 = _token1;

        claimDelay = _claimDelay;

        _owner = address(0);

        require(_liquidityAsset == _token0 || _liquidityAsset == _token1, "invalid liquidity asset");
        liquidityAsset = _liquidityAsset;
        baseAsset = _liquidityAsset == _token0 ? _token1 : _token0;
        minSharesToRedeem = _minSharesToRedeem;

        require(_allocateThreshold >= 0, "invalid allocate threshold");
        allocateThreshold = _allocateThreshold;
    }

    function _initARM(
        address _operatorAddr,
        string calldata name_,
        string calldata symbol_,
        uint64 _fee,
        address _feeCollector,
        address _capManager
    ) external {
        _operator = _operatorAddr;
        _owner = tx.accounts.feePayer.key;
        _name = name_;
        _symbol = symbol_;

        IERC20(liquidityAsset).transferFrom(tx.accounts.feePayer.key, tx.accounts.dataAccount.key, MIN_TOTAL_SUPPLY);

        _mint(DEAD_ACCOUNT, MIN_TOTAL_SUPPLY);

        traderate0 = PRICE_SCALE;
        traderate1 = PRICE_SCALE - MAX_CROSS_PRICE_DEVIATION;
        emit TraderateChanged(traderate0, traderate1);

        (uint64 availableAssets,) = _availableAssets();
        lastAvailableAssets = int128(int64(availableAssets));
        _setFee(_fee);
        _setFeeCollector(_feeCollector);

        capManager = _capManager;
        emit CapManagerUpdated(_capManager);

        crossPrice = PRICE_SCALE;
        emit CrossPriceUpdated(PRICE_SCALE);
    }

    function swapExactTokensForTokens(
        address inToken,
        address outToken,
        uint64 amountIn,
        uint64 amountOutMin,
        address to
    ) external virtual returns (uint64[] memory amounts) {
        uint64 amountOut = _swapExactTokensForTokens(inToken, outToken, amountIn, to);
        require(amountOut >= amountOutMin, "insufficient output");

        amounts = new uint64[](2);
        amounts[0] = amountIn;
        amounts[1] = amountOut;
    }

    function swapExactTokensForTokensWithPath(
        uint64 amountIn,
        uint64 amountOutMin,
        address[] calldata path,
        address to,
        uint64 deadline
    ) external virtual returns (uint64[] memory amounts) {
        require(path.length == 2, "invalid path length");
        _inDeadline(deadline);

        address inToken = path[0];
        address outToken = path[1];

        uint64 amountOut = _swapExactTokensForTokens(inToken, outToken, amountIn, to);

        require(amountOut >= amountOutMin, "insufficient output");

        amounts = new uint64[](2);
        amounts[0] = amountIn;
        amounts[1] = amountOut;
    }

    function swapTokensForExactTokens(
        address inToken,
        address outToken,
        uint64 amountOut,
        uint64 amountInMax,
        address to
    ) external virtual returns (uint64[] memory amounts) {
        uint64 amountIn = _swapTokensForExactTokens(inToken, outToken, amountOut, to);

        require(amountIn <= amountInMax, "excess input");

        amounts = new uint64[](2);
        amounts[0] = amountIn;
        amounts[1] = amountOut;
    }

    function swapTokensForExactTokensWithPath(
        uint64 amountOut,
        uint64 amountInMax,
        address[] calldata path,
        address to,
        uint64 deadline
    ) external virtual returns (uint64[] memory amounts) {
        require(path.length == 2, "invalid path length");
        _inDeadline(deadline);

        address inToken = path[0];
        address outToken = path[1];

        uint64 amountIn = _swapTokensForExactTokens(inToken, outToken, amountOut, to);

        require(amountIn <= amountInMax, "excess input");

        amounts = new uint64[](2);
        amounts[0] = amountIn;
        amounts[1] = amountOut;
    }

    function _inDeadline(uint64 deadline) internal view {
        require(deadline >= block.timestamp, "deadline expired");
    }

    function _transferAsset(address asset, address to, uint64 amount) internal virtual {
        if (asset == liquidityAsset) _requireLiquidityAvailable(amount);
        IERC20(asset).transfer(to, amount);
    }

    function _transferAssetFrom(address asset, address from, address to, uint64 amount) internal virtual {
        IERC20(asset).transferFrom(from, to, amount);
    }

    function _swapExactTokensForTokens(address inToken, address outToken, uint64 amountIn, address to)
        internal
        virtual
        returns (uint64 amountOut)
    {
        uint64 convertedAmountIn = _convert(inToken, amountIn);

        uint64 price;
        if (inToken == token0) {
            require(outToken == token1, "invalid out token");
            price = traderate0;
        } else if (inToken == token1) {
            require(outToken == token0, "invalid out token");
            price = traderate1;
        } else {
            revert("invalid in token");
        }
        amountOut = uint64(uint128(convertedAmountIn) * uint128(price) / uint128(PRICE_SCALE));

        _transferAssetFrom(inToken, tx.accounts.feePayer.key, tx.accounts.dataAccount.key, amountIn);
        _transferAsset(outToken, to, amountOut);
    }

    function _swapTokensForExactTokens(address inToken, address outToken, uint64 amountOut, address to)
        internal
        virtual
        returns (uint64 amountIn)
    {
        uint64 convertedAmountOut = _convert(outToken, amountOut);

        uint64 price;
        if (inToken == token0) {
            require(outToken == token1, "invalid out token");
            price = traderate0;
        } else if (inToken == token1) {
            require(outToken == token0, "invalid out token");
            price = traderate1;
        } else {
            revert("invalid in token");
        }
        amountIn = uint64((uint128(convertedAmountOut) * uint128(PRICE_SCALE)) / uint128(price)) + 3;

        _transferAssetFrom(inToken, tx.accounts.feePayer.key, tx.accounts.dataAccount.key, amountIn);
        _transferAsset(outToken, to, amountOut);
    }

    function _convert(address token, uint64 amount) internal view virtual returns (uint64) {
        return amount;
    }

    function getReserves() external view returns (uint64 reserve0, uint64 reserve1) {
        uint128 outstandingWithdrawals = withdrawsQueued - withdrawsClaimed;

        uint64 liquidityAssetBalance = IERC20(liquidityAsset).balanceOf(tx.accounts.dataAccount.key);
        uint64 baseAssetBalance = IERC20(baseAsset).balanceOf(tx.accounts.dataAccount.key);

        reserve0 = outstandingWithdrawals > liquidityAssetBalance ? 0 : liquidityAssetBalance - uint64(outstandingWithdrawals);
        reserve1 = baseAssetBalance;

        if (token0 == baseAsset) {
            uint64 temp = reserve0;
            reserve0 = reserve1;
            reserve1 = temp;
        }
    }

    function setPrices(
        uint64 buyT1,
        uint64 sellT1
    ) external onlyOperatorOrOwner {
        require(sellT1 >= crossPrice, "sell price too low");
        require(buyT1 < crossPrice, "buy price too high");

        traderate0 = uint64(uint128(PRICE_SCALE) * uint128(PRICE_SCALE) / uint128(sellT1));
        traderate1 = buyT1;

        emit TraderateChanged(traderate0, traderate1);
    }

    function setCrossPrice(
        uint64 newCrossPrice
    ) external onlyOwner {
        require(newCrossPrice >= PRICE_SCALE - MAX_CROSS_PRICE_DEVIATION, "cross price too low");
        require(newCrossPrice <= PRICE_SCALE, "cross price too high");
        require(uint64(uint128(PRICE_SCALE) * uint128(PRICE_SCALE) / uint128(traderate0)) >= newCrossPrice, "sell price too low");
        require(traderate1 < newCrossPrice, "buy price too high");

        if (newCrossPrice < crossPrice) {
            require(IERC20(baseAsset).balanceOf(tx.accounts.dataAccount.key) < MIN_TOTAL_SUPPLY, "too many base assets");
        }

        crossPrice = newCrossPrice;
        emit CrossPriceUpdated(newCrossPrice);
    }

    function previewDeposit(uint64 assets) external view returns (uint64 shares) {
        shares = convertToShares(assets);
    }

    function deposit(
        uint64 assets
    ) external whenNotPaused returns (uint64 shares) {
        shares = _deposit(assets, tx.accounts.feePayer.key);
    }

    function depositTo(
        uint64 assets,
        address receiver
    ) external whenNotPaused returns (uint64 shares) {
        shares = _deposit(assets, receiver);
    }

    function _deposit(uint64 assets, address receiver) internal returns (uint64 shares) {
        require(totalAssets() > MIN_TOTAL_SUPPLY || withdrawsQueued == withdrawsClaimed, "insolvent");

        shares = convertToShares(assets);

        lastAvailableAssets += int128(int64(assets));

        IERC20(liquidityAsset).transferFrom(tx.accounts.feePayer.key, tx.accounts.dataAccount.key, assets);

        _mint(receiver, shares);

        if (capManager != address(0)) {
            ICapManager(capManager).postDepositHook(receiver, assets);
        }

        emit Deposit(receiver, assets, shares);
    }

    function previewRedeem(uint64 shares) external view returns (uint64 assets) {
        assets = convertToAssets(shares);
    }

    function requestRedeem(
        uint64 shares
    ) external whenNotPaused returns (uint64 requestId, uint64 assets) {
        assets = convertToAssets(shares);

        requestId = nextWithdrawalIndex;
        nextWithdrawalIndex = requestId + 1;

        uint128 queued = uint128(withdrawsQueued) + uint128(assets);
        withdrawsQueued = queued;

        uint40 claimTimestamp = uint40(block.timestamp + claimDelay);

        withdrawalRequests[requestId] = WithdrawalRequest({
            withdrawer: tx.accounts.feePayer.key,
            claimed: false,
            claimTimestamp: claimTimestamp,
            assets: uint128(assets),
            queued: queued,
            shares: uint128(shares)
        });

        _burn(tx.accounts.feePayer.key, shares);

        lastAvailableAssets -= int128(int64(assets));

        emit RedeemRequested(tx.accounts.feePayer.key, requestId, assets, queued, claimTimestamp);
    }

    function claimRedeem(
        uint64 requestId
    ) external returns (uint64 assets) {
        WithdrawalRequest memory request = withdrawalRequests[requestId];

        require(request.claimTimestamp <= block.timestamp, "claim delay not met");
        require(request.queued <= claimable(), "queue pending liquidity");
        require(request.withdrawer == tx.accounts.feePayer.key || tx.accounts.feePayer.key == _operator, "not requester or operator");
        require(request.claimed == false, "already claimed");

        uint64 assetsAtClaim = request.shares > 0 ? convertToAssets(uint64(request.shares)) : uint64(request.assets);
        assets = uint64(request.assets) < assetsAtClaim ? uint64(request.assets) : assetsAtClaim;

        withdrawalRequests[requestId].claimed = true;
        withdrawsClaimed += request.assets;

        address activeMarketMem = activeMarket;
        if (activeMarketMem != address(0)) {
            uint64 liquidityInARM = IERC20(liquidityAsset).balanceOf(tx.accounts.dataAccount.key);

            if (assets > liquidityInARM) {
                uint64 liquidityFromMarket = assets - liquidityInARM;
                IERC4626(activeMarketMem).withdraw(liquidityFromMarket, tx.accounts.dataAccount.key, tx.accounts.dataAccount.key);
            }
        }

        IERC20(liquidityAsset).transfer(request.withdrawer, assets);

        emit RedeemClaimed(request.withdrawer, requestId, assets);
    }

    function claimable() public view returns (uint128 claimableAmount) {
        claimableAmount = withdrawsClaimed + uint128(IERC20(liquidityAsset).balanceOf(tx.accounts.dataAccount.key));

        address activeMarketMem = activeMarket;
        if (activeMarketMem != address(0)) {
            claimableAmount += uint128(IERC4626(activeMarketMem).maxWithdraw(tx.accounts.dataAccount.key));
        }
    }

    function _requireLiquidityAvailable(uint64 amount) internal view {
        uint128 outstandingWithdrawals = withdrawsQueued - withdrawsClaimed;

        if (outstandingWithdrawals == 0) return;

        require(
            uint128(amount) + outstandingWithdrawals <= uint128(IERC20(liquidityAsset).balanceOf(tx.accounts.dataAccount.key)),
            "insufficient liquidity"
        );
    }

    function totalAssets() public view virtual returns (uint64) {
        (uint64 fees, uint64 newAvailableAssets) = _feesAccrued();

        if (uint128(fees) + uint128(MIN_TOTAL_SUPPLY) >= uint128(newAvailableAssets)) return MIN_TOTAL_SUPPLY;

        return newAvailableAssets - fees;
    }

    function asset() external view virtual returns (address) {
        return liquidityAsset;
    }

    function _availableAssets() internal view returns (uint64 availableAssets, uint128 outstandingWithdrawals) {
        uint64 baseConvertedToLiquid = _convert(baseAsset, IERC20(baseAsset).balanceOf(tx.accounts.dataAccount.key));

        uint128 assets = uint128(IERC20(liquidityAsset).balanceOf(tx.accounts.dataAccount.key))
            + uint128(_externalWithdrawQueue())
            + uint128(baseConvertedToLiquid) * uint128(crossPrice) / uint128(PRICE_SCALE);

        address activeMarketMem = activeMarket;
        if (activeMarketMem != address(0)) {
            uint64 allShares = IERC4626(activeMarketMem).balanceOf(tx.accounts.dataAccount.key);
            assets += uint128(IERC4626(activeMarketMem).convertToAssets(allShares));
        }

        outstandingWithdrawals = withdrawsQueued - withdrawsClaimed;

        if (assets < outstandingWithdrawals) {
            return (0, outstandingWithdrawals);
        }

        availableAssets = uint64(assets - outstandingWithdrawals);
    }

    function _externalWithdrawQueue() internal view virtual returns (uint64 assets);

    function convertToShares(uint64 assets) public view returns (uint64 shares) {
        shares = uint64(uint128(assets) * uint128(totalSupply()) / uint128(totalAssets()));
    }

    function convertToAssets(uint64 shares) public view returns (uint64 assets) {
        assets = uint64(uint128(shares) * uint128(totalAssets()) / uint128(totalSupply()));
    }

    function setFee(
        uint64 _fee
    ) external onlyOwner {
        _setFee(_fee);
    }

    function setFeeCollector(
        address _feeCollector
    ) external onlyOwner {
        _setFeeCollector(_feeCollector);
    }

    function _setFee(uint64 _fee) internal {
        require(_fee <= FEE_SCALE / 2, "fee too high");

        collectFees();

        fee = uint16(_fee);

        emit FeeUpdated(_fee);
    }

    function _setFeeCollector(address _feeCollector) internal {
        require(_feeCollector != address(0), "invalid fee collector");

        feeCollector = _feeCollector;

        emit FeeCollectorUpdated(_feeCollector);
    }

    function collectFees() public returns (uint64 fees) {
        uint64 newAvailableAssets;
        (fees, newAvailableAssets) = _feesAccrued();

        lastAvailableAssets = int128(int64(newAvailableAssets)) - int128(int64(fees));

        if (fees == 0) return 0;

        _requireLiquidityAvailable(fees);
        require(fees <= IERC20(liquidityAsset).balanceOf(tx.accounts.dataAccount.key), "insufficient liquidity");

        IERC20(liquidityAsset).transfer(feeCollector, fees);

        emit FeeCollected(feeCollector, fees);
    }

    function feesAccrued() external view returns (uint64 fees) {
        (fees,) = _feesAccrued();
    }

    function _feesAccrued() internal view returns (uint64 fees, uint64 newAvailableAssets) {
        (newAvailableAssets,) = _availableAssets();

        int128 assetIncrease = int128(int64(newAvailableAssets)) - lastAvailableAssets;

        if (assetIncrease <= 0) return (0, newAvailableAssets);

        fees = uint64(uint128(assetIncrease) * uint128(fee) / uint128(FEE_SCALE));
    }

    function addMarkets(
        address[] calldata _markets
    ) external onlyOwner {
        for (uint64 i = 0; i < _markets.length; ++i) {
            address market = _markets[i];
            require(market != address(0), "invalid market");
            require(!supportedMarkets[market], "market already supported");
            require(IERC4626(market).asset() == liquidityAsset, "invalid market asset");

            supportedMarkets[market] = true;

            emit MarketAdded(market);
        }
    }

    function removeMarket(
        address _market
    ) external onlyOwner {
        require(_market != address(0), "invalid market");
        require(supportedMarkets[_market], "market not supported");
        require(_market != activeMarket, "market in active");

        supportedMarkets[_market] = false;

        emit MarketRemoved(_market);
    }

    function setActiveMarket(
        address _market
    ) external onlyOperatorOrOwner {
        require(_market == address(0) || supportedMarkets[_market], "market not supported");
        address previousActiveMarket = activeMarket;
        if (previousActiveMarket == _market) return;

        if (previousActiveMarket != address(0)) {
            uint64 shares = IERC4626(previousActiveMarket).balanceOf(tx.accounts.dataAccount.key);

            if (shares > 0) {
                IERC4626(previousActiveMarket).redeem(shares, tx.accounts.dataAccount.key, tx.accounts.dataAccount.key);
            }
        }

        activeMarket = _market;

        emit ActiveMarketUpdated(_market);

        if (_market == address(0)) return;

        _allocate();
    }

    function allocate() external returns (int64 targetLiquidityDelta, int64 actualLiquidityDelta) {
        require(activeMarket != address(0), "no active market");

        return _allocate();
    }

    function _allocate() internal returns (int64 targetLiquidityDelta, int64 actualLiquidityDelta) {
        (uint64 availableAssets, uint128 outstandingWithdrawals) = _availableAssets();
        if (availableAssets == 0) return (0, 0);
        uint64 targetArmLiquidity = uint64(uint128(availableAssets) * uint128(armBuffer) / uint128(1000000000000000000));

        int64 currentArmLiquidity = int64(IERC20(liquidityAsset).balanceOf(tx.accounts.dataAccount.key))
            - int64(outstandingWithdrawals);

        targetLiquidityDelta = currentArmLiquidity - int64(targetArmLiquidity);

        address activeMarketMem = activeMarket;

        if (targetLiquidityDelta > int64(allocateThreshold)) {
            uint64 depositAmount = uint64(targetLiquidityDelta);

            IERC20(liquidityAsset).approve(activeMarketMem, depositAmount);
            IERC4626(activeMarketMem).deposit(depositAmount, tx.accounts.dataAccount.key);

            actualLiquidityDelta = int64(depositAmount);
        } else if (targetLiquidityDelta < 0) {
            uint64 availableMarketAssets = IERC4626(activeMarketMem).maxWithdraw(tx.accounts.dataAccount.key);
            uint64 desiredWithdrawAmount = uint64(-targetLiquidityDelta);

            if (availableMarketAssets < desiredWithdrawAmount) {
                uint64 shares = IERC4626(activeMarketMem).maxRedeem(tx.accounts.dataAccount.key);
                if (shares <= minSharesToRedeem) return (targetLiquidityDelta, 0);
                uint64 redeemedAssets = IERC4626(activeMarketMem).redeem(shares, tx.accounts.dataAccount.key, tx.accounts.dataAccount.key);
                actualLiquidityDelta = -int64(redeemedAssets);
            } else {
                IERC4626(activeMarketMem).withdraw(desiredWithdrawAmount, tx.accounts.dataAccount.key, tx.accounts.dataAccount.key);
                actualLiquidityDelta = -int64(desiredWithdrawAmount);
            }
        }

        emit Allocated(activeMarketMem, targetLiquidityDelta, actualLiquidityDelta);
    }

    function setCapManager(
        address _capManager
    ) external onlyOwner {
        capManager = _capManager;

        emit CapManagerUpdated(_capManager);
    }

    function setARMBuffer(
        uint64 _armBuffer
    ) external onlyOperatorOrOwner {
        require(_armBuffer <= 1000000000000000000, "invalid arm buffer");
        armBuffer = _armBuffer;

        emit ARMBufferUpdated(_armBuffer);
    }

    function pause() external onlyOperatorOrOwner {
        paused = true;
        emit Paused(tx.accounts.feePayer.key);
    }

    function unpause() external onlyOwner {
        paused = false;
        emit Unpaused(tx.accounts.feePayer.key);
    }

    function name() public view returns (string memory) {
        return _name;
    }

    function symbol() public view returns (string memory) {
        return _symbol;
    }

    function decimals() public pure returns (uint8) {
        return 18;
    }

    function totalSupply() public view returns (uint64) {
        return _totalSupply;
    }

    function balanceOf(address account) public view returns (uint64) {
        return _balances[account];
    }

    function transfer(address to, uint64 amount) public returns (bool) {
        _transfer(tx.accounts.feePayer.key, to, amount);
        return true;
    }

    function allowance(address ownerAddr, address spender) public view returns (uint64) {
        return _allowances[ownerAddr][spender];
    }

    function approve(address spender, uint64 amount) public returns (bool) {
        _allowances[tx.accounts.feePayer.key][spender] = amount;
        emit Approval(tx.accounts.feePayer.key, spender, amount);
        return true;
    }

    function transferFrom(address from, address to, uint64 amount) public returns (bool) {
        uint64 currentAllowance = _allowances[from][tx.accounts.feePayer.key];
        require(currentAllowance >= amount, "insufficient allowance");
        _allowances[from][tx.accounts.feePayer.key] = currentAllowance - amount;
        _transfer(from, to, amount);
        return true;
    }

    function _transfer(address from, address to, uint64 amount) internal {
        require(from != address(0), "from zero");
        require(to != address(0), "to zero");
        require(_balances[from] >= amount, "insufficient balance");
        _balances[from] -= amount;
        _balances[to] += amount;
        emit Transfer(from, to, amount);
    }

    function _mint(address account, uint64 amount) internal {
        require(account != address(0), "mint to zero");
        _totalSupply += amount;
        _balances[account] += amount;
        emit Transfer(address(0), account, amount);
    }

    function _burn(address account, uint64 amount) internal {
        require(account != address(0), "burn from zero");
        require(_balances[account] >= amount, "insufficient balance");
        _balances[account] -= amount;
        _totalSupply -= amount;
        emit Transfer(account, address(0), amount);
    }
}