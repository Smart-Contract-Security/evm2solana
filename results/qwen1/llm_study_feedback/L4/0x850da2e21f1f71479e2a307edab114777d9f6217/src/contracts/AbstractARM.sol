// SPDX-License-Identifier: BUSL-1.1
pragma solidity ^0.8.23;

interface IERC20 {
    function decimals() external view returns (uint8);
    function balanceOf(address account) external view returns (uint256);
    function transfer(address to, uint256 amount) external returns (bool);
    function transferFrom(address from, address to, uint256 amount) external returns (bool);
    function approve(address spender, uint256 amount) external returns (bool);
}

interface IERC4626 is IERC20 {
    function asset() external view returns (address);
    function maxWithdraw(address owner) external view returns (uint256);
    function maxRedeem(address owner) external view returns (uint256);
    function convertToAssets(uint256 shares) external view returns (uint256);
    function deposit(uint256 assets, address receiver) external returns (uint256);
    function withdraw(uint256 assets, address receiver, address owner) external returns (uint256);
    function redeem(uint256 shares, address receiver, address owner) external returns (uint256);
}

interface ICapManager {
    function postDepositHook(address receiver, uint256 assets) external;
}

library SafeCast {
    function toInt128(int256 value) internal pure returns (int128) {
        require(value >= type(int128).min && value <= type(int128).max);
        return int128(value);
    }
    function toInt256(uint256 value) internal pure returns (int256) {
        require(value <= uint256(type(int256).max));
        return int256(value);
    }
    function toUint16(uint256 value) internal pure returns (uint16) {
        require(value <= type(uint16).max);
        return uint16(value);
    }
    function toUint128(uint256 value) internal pure returns (uint128) {
        require(value <= type(uint128).max);
        return uint128(value);
    }
    function toUint256(int256 value) internal pure returns (uint256) {
        require(value >= 0);
        return uint256(value);
    }
}

contract OwnableOperable {
    address private _owner;
    address public operator;

    modifier onlyOwner(address caller) {
        require(caller == _owner);
        _;
    }

    modifier onlyOperatorOrOwner(address caller) {
        require(caller == _owner || caller == operator);
        _;
    }

    function _setOwner(address newOwner) internal {
        _owner = newOwner;
    }

    function _initOwnableOperable(address caller, address _operator) internal {
        _owner = caller;
        operator = _operator;
    }
}

abstract contract ERC20Upgradeable {
    string private _name;
    string private _symbol;
    mapping(address => uint256) private _balances;
    mapping(address => mapping(address => uint256)) private _allowances;
    uint256 private _totalSupply;

    function __ERC20_init(string memory name_, string memory symbol_) internal {
        _name = name_;
        _symbol = symbol_;
    }

    function totalSupply() public view virtual returns (uint256) {
        return _totalSupply;
    }

    function balanceOf(address account) public view virtual returns (uint256) {
        return _balances[account];
    }

    function _mint(address account, uint256 amount) internal virtual {
        require(account != address(0));
        _totalSupply += amount;
        _balances[account] += amount;
    }

    function _burn(address account, uint256 amount) internal virtual {
        require(account != address(0));
        uint256 accountBalance = _balances[account];
        require(accountBalance >= amount);
        unchecked {
            _balances[account] = accountBalance - amount;
            _totalSupply -= amount;
        }
    }
}

abstract contract AbstractARM is OwnableOperable, ERC20Upgradeable {
    uint256 public constant MAX_CROSS_PRICE_DEVIATION = 20e32;
    uint256 public constant PRICE_SCALE = 1e36;
    uint256 internal constant MIN_TOTAL_SUPPLY = 1e12;
    address internal constant DEAD_ACCOUNT = address(0xdead);
    uint256 public constant FEE_SCALE = 10000;

    uint256 public minSharesToRedeem;
    int256 public allocateThreshold;
    address public liquidityAsset;
    address public baseAsset;
    address public token0;
    address public token1;
    uint256 public claimDelay;

    uint256 public traderate0;
    uint256 public traderate1;
    uint256 public crossPrice;

    uint128 public withdrawsQueued;
    uint128 public withdrawsClaimed;
    uint256 public nextWithdrawalIndex;

    struct WithdrawalRequest {
        address withdrawer;
        bool claimed;
        uint40 claimTimestamp;
        uint128 assets;
        uint128 queued;
        uint128 shares;
    }

    mapping(uint256 => WithdrawalRequest) public withdrawalRequests;

    uint16 public fee;
    int128 public lastAvailableAssets;
    address public feeCollector;
    address public capManager;

    address public activeMarket;
    mapping(address => bool) public supportedMarkets;
    uint256 public armBuffer;

    bool public paused;

    event TraderateChanged(uint256 traderate0, uint256 traderate1);
    event CrossPriceUpdated(uint256 crossPrice);
    event Deposit(address indexed owner, uint256 assets, uint256 shares);
    event RedeemRequested(
        address indexed withdrawer, uint256 indexed requestId, uint256 assets, uint256 queued, uint256 claimTimestamp
    );
    event RedeemClaimed(address indexed withdrawer, uint256 indexed requestId, uint256 assets);
    event FeeCollected(address indexed feeCollector, uint256 fee);
    event FeeUpdated(uint256 fee);
    event FeeCollectorUpdated(address indexed newFeeCollector);
    event CapManagerUpdated(address indexed capManager);
    event ActiveMarketUpdated(address indexed market);
    event MarketAdded(address indexed market);
    event MarketRemoved(address indexed market);
    event ARMBufferUpdated(uint256 armBuffer);
    event Allocated(address indexed market, int256 targetLiquidityDelta, int256 actualLiquidityDelta);
    event Paused(address indexed account);
    event Unpaused(address indexed account);

    modifier whenNotPaused() {
        require(!paused);
        _;
    }

    constructor(
        address _token0,
        address _token1,
        address _liquidityAsset,
        uint256 _claimDelay,
        uint256 _minSharesToRedeem,
        int256 _allocateThreshold
    ) {
        require(IERC20(_token0).decimals() == 18);
        require(IERC20(_token1).decimals() == 18);

        token0 = _token0;
        token1 = _token1;

        claimDelay = _claimDelay;

        _setOwner(address(0));

        require(_liquidityAsset == token0 || _liquidityAsset == token1);
        liquidityAsset = _liquidityAsset;
        baseAsset = _liquidityAsset == _token0 ? _token1 : _token0;
        minSharesToRedeem = _minSharesToRedeem;

        require(_allocateThreshold >= 0);
        allocateThreshold = _allocateThreshold;
    }

    function _initARM(
        address caller,
        address _operator,
        string calldata _name,
        string calldata _symbol,
        uint256 _fee,
        address _feeCollector,
        address _capManager
    ) internal {
        _initOwnableOperable(caller, _operator);

        __ERC20_init(_name, _symbol);

        IERC20(liquidityAsset).transferFrom(caller, address(this), MIN_TOTAL_SUPPLY);

        _mint(DEAD_ACCOUNT, MIN_TOTAL_SUPPLY);

        traderate0 = PRICE_SCALE;
        traderate1 = PRICE_SCALE - MAX_CROSS_PRICE_DEVIATION;
        emit TraderateChanged(traderate0, traderate1);

        (uint256 availableAssets,) = _availableAssets();
        lastAvailableAssets = SafeCast.toInt128(SafeCast.toInt256(availableAssets));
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
        uint256 amountIn,
        uint256 amountOutMin,
        address to,
        address caller
    ) external virtual returns (uint256[] memory amounts) {
        uint256 amountOut = _swapExactTokensForTokens(inToken, outToken, amountIn, to, caller);
        require(amountOut >= amountOutMin);

        amounts = new uint256[](2);
        amounts[0] = amountIn;
        amounts[1] = amountOut;
    }

    function swapExactTokensForTokensPath(
        uint256 amountIn,
        uint256 amountOutMin,
        address[] calldata path,
        address to,
        uint256 deadline,
        address caller
    ) external virtual returns (uint256[] memory amounts) {
        require(path.length == 2);
        _inDeadline(deadline);

        address inToken = path[0];
        address outToken = path[1];

        uint256 amountOut = _swapExactTokensForTokens(inToken, outToken, amountIn, to, caller);

        require(amountOut >= amountOutMin);

        amounts = new uint256[](2);
        amounts[0] = amountIn;
        amounts[1] = amountOut;
    }

    function swapTokensForExactTokens(
        address inToken,
        address outToken,
        uint256 amountOut,
        uint256 amountInMax,
        address to,
        address caller
    ) external virtual returns (uint256[] memory amounts) {
        uint256 amountIn = _swapTokensForExactTokens(inToken, outToken, amountOut, to, caller);

        require(amountIn <= amountInMax);

        amounts = new uint256[](2);
        amounts[0] = amountIn;
        amounts[1] = amountOut;
    }

    function swapTokensForExactTokensPath(
        uint256 amountOut,
        uint256 amountInMax,
        address[] calldata path,
        address to,
        uint256 deadline,
        address caller
    ) external virtual returns (uint256[] memory amounts) {
        require(path.length == 2);
        _inDeadline(deadline);

        address inToken = path[0];
        address outToken = path[1];

        uint256 amountIn = _swapTokensForExactTokens(inToken, outToken, amountOut, to, caller);

        require(amountIn <= amountInMax);

        amounts = new uint256[](2);
        amounts[0] = amountIn;
        amounts[1] = amountOut;
    }

    function _inDeadline(uint256 deadline) internal view {
        require(deadline >= block.timestamp);
    }

    function _transferAsset(address asset, address to, uint256 amount) internal virtual {
        if (asset == liquidityAsset) _requireLiquidityAvailable(amount);

        IERC20(asset).transfer(to, amount);
    }

    function _transferAssetFrom(address asset, address from, address to, uint256 amount) internal virtual {
        IERC20(asset).transferFrom(from, to, amount);
    }

    function _swapExactTokensForTokens(address inToken, address outToken, uint256 amountIn, address to, address caller)
        internal
        virtual
        returns (uint256 amountOut)
    {
        uint256 convertedAmountIn = _convert(inToken, amountIn);

        uint256 price;
        if (inToken == token0) {
            require(outToken == token1);
            price = traderate0;
        } else if (inToken == token1) {
            require(outToken == token0);
            price = traderate1;
        } else {
            revert();
        }
        amountOut = convertedAmountIn * price / PRICE_SCALE;

        _transferAssetFrom(inToken, caller, address(this), amountIn);

        _transferAsset(outToken, to, amountOut);
    }

    function _swapTokensForExactTokens(address inToken, address outToken, uint256 amountOut, address to, address caller)
        internal
        virtual
        returns (uint256 amountIn)
    {
        uint256 convertedAmountOut = _convert(outToken, amountOut);

        uint256 price;
        if (inToken == token0) {
            require(outToken == token1);
            price = traderate0;
        } else if (inToken == token1) {
            require(outToken == token0);
            price = traderate1;
        } else {
            revert();
        }
        amountIn = ((convertedAmountOut * PRICE_SCALE) / price) + 3;

        _transferAssetFrom(inToken, caller, address(this), amountIn);

        _transferAsset(outToken, to, amountOut);
    }

    function _convert(address token, uint256 amount) internal view virtual returns (uint256) {
        return amount;
    }

    function getReserves() external view returns (uint256 reserve0, uint256 reserve1) {
        uint256 outstandingWithdrawals = withdrawsQueued - withdrawsClaimed;

        uint256 liquidityAssetBalance = IERC20(liquidityAsset).balanceOf(address(this));
        uint256 baseAssetBalance = IERC20(baseAsset).balanceOf(address(this));

        reserve0 = outstandingWithdrawals > liquidityAssetBalance ? 0 : liquidityAssetBalance - outstandingWithdrawals;
        reserve1 = baseAssetBalance;

        if (token0 == baseAsset) (reserve0, reserve1) = (reserve1, reserve0);
    }

    function setPrices(uint256 buyT1, uint256 sellT1, address caller) external onlyOperatorOrOwner(caller) {
        require(sellT1 >= crossPrice);
        require(buyT1 < crossPrice);

        traderate0 = PRICE_SCALE * PRICE_SCALE / sellT1;
        traderate1 = buyT1;

        emit TraderateChanged(traderate0, traderate1);
    }

    function setCrossPrice(uint256 newCrossPrice, address caller) external onlyOwner(caller) {
        require(newCrossPrice >= PRICE_SCALE - MAX_CROSS_PRICE_DEVIATION);
        require(newCrossPrice <= PRICE_SCALE);
        require(PRICE_SCALE * PRICE_SCALE / traderate0 >= newCrossPrice);
        require(traderate1 < newCrossPrice);

        if (newCrossPrice < crossPrice) {
            require(IERC20(baseAsset).balanceOf(address(this)) < MIN_TOTAL_SUPPLY);
        }

        crossPrice = newCrossPrice;

        emit CrossPriceUpdated(newCrossPrice);
    }

    function previewDeposit(uint256 assets) external view returns (uint256 shares) {
        shares = convertToShares(assets);
    }

    function deposit(uint256 assets, address caller) external whenNotPaused returns (uint256 shares) {
        shares = _deposit(assets, caller, caller);
    }

    function depositTo(uint256 assets, address receiver, address caller) external whenNotPaused returns (uint256 shares) {
        shares = _deposit(assets, receiver, caller);
    }

    function _deposit(uint256 assets, address receiver, address caller) internal returns (uint256 shares) {
        require(totalAssets() > MIN_TOTAL_SUPPLY || withdrawsQueued == withdrawsClaimed);

        shares = convertToShares(assets);

        lastAvailableAssets += SafeCast.toInt128(SafeCast.toInt256(assets));

        IERC20(liquidityAsset).transferFrom(caller, address(this), assets);

        _mint(receiver, shares);

        if (capManager != address(0)) {
            ICapManager(capManager).postDepositHook(receiver, assets);
        }

        emit Deposit(receiver, assets, shares);
    }

    function previewRedeem(uint256 shares) external view returns (uint256 assets) {
        assets = convertToAssets(shares);
    }

    function requestRedeem(uint256 shares, address caller) external whenNotPaused returns (uint256 requestId, uint256 assets) {
        assets = convertToAssets(shares);

        requestId = nextWithdrawalIndex;
        nextWithdrawalIndex = requestId + 1;

        uint128 queued = SafeCast.toUint128(withdrawsQueued + assets);
        withdrawsQueued = queued;

        uint40 claimTimestamp = uint40(block.timestamp + claimDelay);

        withdrawalRequests[requestId] = WithdrawalRequest({
            withdrawer: caller,
            claimed: false,
            claimTimestamp: claimTimestamp,
            assets: SafeCast.toUint128(assets),
            queued: queued,
            shares: SafeCast.toUint128(shares)
        });

        _burn(caller, shares);

        lastAvailableAssets -= SafeCast.toInt128(SafeCast.toInt256(assets));

        emit RedeemRequested(caller, requestId, assets, queued, claimTimestamp);
    }

    function claimRedeem(uint256 requestId, address caller) external returns (uint256 assets) {
        WithdrawalRequest memory request = withdrawalRequests[requestId];

        require(request.claimTimestamp <= block.timestamp);
        require(request.queued <= claimable());
        require(request.withdrawer == caller || caller == operator);
        require(request.claimed == false);

        uint256 assetsAtClaim = request.shares > 0 ? convertToAssets(request.shares) : request.assets;
        assets = request.assets < assetsAtClaim ? request.assets : assetsAtClaim;

        withdrawalRequests[requestId].claimed = true;
        withdrawsClaimed += SafeCast.toUint128(request.assets);

        address activeMarketMem = activeMarket;
        if (activeMarketMem != address(0)) {
            uint256 liquidityInARM = IERC20(liquidityAsset).balanceOf(address(this));

            if (assets > liquidityInARM) {
                uint256 liquidityFromMarket = assets - liquidityInARM;
                IERC4626(activeMarketMem).withdraw(liquidityFromMarket, address(this), address(this));
            }
        }

        IERC20(liquidityAsset).transfer(request.withdrawer, assets);

        emit RedeemClaimed(request.withdrawer, requestId, assets);
    }

    function claimable() public view returns (uint256 claimableAmount) {
        claimableAmount = withdrawsClaimed + IERC20(liquidityAsset).balanceOf(address(this));

        address activeMarketMem = activeMarket;
        if (activeMarketMem != address(0)) {
            claimableAmount += IERC4626(activeMarketMem).maxWithdraw(address(this));
        }
    }

    function _requireLiquidityAvailable(uint256 amount) internal view {
        uint256 outstandingWithdrawals = withdrawsQueued - withdrawsClaimed;

        if (outstandingWithdrawals == 0) return;

        require(
            amount + outstandingWithdrawals <= IERC20(liquidityAsset).balanceOf(address(this))
        );
    }

    function totalAssets() public view virtual returns (uint256) {
        (uint256 fees, uint256 newAvailableAssets) = _feesAccrued();

        if (fees + MIN_TOTAL_SUPPLY >= newAvailableAssets) return MIN_TOTAL_SUPPLY;

        return newAvailableAssets - fees;
    }

    function asset() external view virtual returns (address) {
        return liquidityAsset;
    }

    function _availableAssets() internal view returns (uint256 availableAssets, uint256 outstandingWithdrawals) {
        uint256 baseConvertedToLiquid = _convert(baseAsset, IERC20(baseAsset).balanceOf(address(this)));

        uint256 assets = IERC20(liquidityAsset).balanceOf(address(this)) + _externalWithdrawQueue()
            + baseConvertedToLiquid * crossPrice / PRICE_SCALE;

        address activeMarketMem = activeMarket;
        if (activeMarketMem != address(0)) {
            uint256 allShares = IERC4626(activeMarketMem).balanceOf(address(this));
            assets += IERC4626(activeMarketMem).convertToAssets(allShares);
        }

        outstandingWithdrawals = withdrawsQueued - withdrawsClaimed;

        if (assets < outstandingWithdrawals) {
            return (0, outstandingWithdrawals);
        }

        availableAssets = assets - outstandingWithdrawals;
    }

    function _externalWithdrawQueue() internal view virtual returns (uint256 assets);

    function convertToShares(uint256 assets) public view returns (uint256 shares) {
        shares = assets * totalSupply() / totalAssets();
    }

    function convertToAssets(uint256 shares) public view returns (uint256 assets) {
        assets = (shares * totalAssets()) / totalSupply();
    }

    function setFee(uint256 _fee, address caller) external onlyOwner(caller) {
        _setFee(_fee);
    }

    function setFeeCollector(address _feeCollector, address caller) external onlyOwner(caller) {
        _setFeeCollector(_feeCollector);
    }

    function _setFee(uint256 _fee) internal {
        require(_fee <= FEE_SCALE / 2);

        collectFees();

        fee = SafeCast.toUint16(_fee);

        emit FeeUpdated(_fee);
    }

    function _setFeeCollector(address _feeCollector) internal {
        require(_feeCollector != address(0));

        feeCollector = _feeCollector;

        emit FeeCollectorUpdated(_feeCollector);
    }

    function collectFees() public returns (uint256 fees) {
        uint256 newAvailableAssets;
        (fees, newAvailableAssets) = _feesAccrued();

        lastAvailableAssets = SafeCast.toInt128(SafeCast.toInt256(newAvailableAssets) - SafeCast.toInt256(fees));

        if (fees == 0) return 0;

        _requireLiquidityAvailable(fees);
        require(fees <= IERC20(liquidityAsset).balanceOf(address(this)));

        IERC20(liquidityAsset).transfer(feeCollector, fees);

        emit FeeCollected(feeCollector, fees);
    }

    function feesAccrued() external view returns (uint256 fees) {
        (fees,) = _feesAccrued();
    }

    function _feesAccrued() internal view returns (uint256 fees, uint256 newAvailableAssets) {
        (newAvailableAssets,) = _availableAssets();

        int256 assetIncrease = SafeCast.toInt256(newAvailableAssets) - lastAvailableAssets;

        if (assetIncrease <= 0) return (0, newAvailableAssets);

        fees = SafeCast.toUint256(assetIncrease) * fee / FEE_SCALE;
    }

    function addMarkets(address[] calldata _markets, address caller) external onlyOwner(caller) {
        for (uint256 i = 0; i < _markets.length; ++i) {
            address market = _markets[i];
            require(market != address(0));
            require(!supportedMarkets[market]);
            require(IERC4626(market).asset() == liquidityAsset);

            supportedMarkets[market] = true;

            emit MarketAdded(market);
        }
    }

    function removeMarket(address _market, address caller) external onlyOwner(caller) {
        require(_market != address(0));
        require(supportedMarkets[_market]);
        require(_market != activeMarket);

        supportedMarkets[_market] = false;

        emit MarketRemoved(_market);
    }

    function setActiveMarket(address _market, address caller) external onlyOperatorOrOwner(caller) {
        require(_market == address(0) || supportedMarkets[_market]);
        address previousActiveMarket = activeMarket;
        if (previousActiveMarket == _market) return;

        if (previousActiveMarket != address(0)) {
            uint256 shares = IERC4626(previousActiveMarket).balanceOf(address(this));

            if (shares > 0) {
                IERC4626(previousActiveMarket).redeem(shares, address(this), address(this));
            }
        }

        activeMarket = _market;

        emit ActiveMarketUpdated(_market);

        if (_market == address(0)) return;

        _allocate();
    }

    function allocate(address caller) external returns (int256 targetLiquidityDelta, int256 actualLiquidityDelta) {
        require(activeMarket != address(0));

        return _allocate();
    }

    function _allocate() internal returns (int256 targetLiquidityDelta, int256 actualLiquidityDelta) {
        (uint256 availableAssets, uint256 outstandingWithdrawals) = _availableAssets();
        if (availableAssets == 0) return (0, 0);
        uint256 targetArmLiquidity = availableAssets * armBuffer / 1e18;

        int256 currentArmLiquidity = SafeCast.toInt256(IERC20(liquidityAsset).balanceOf(address(this)))
            - SafeCast.toInt256(outstandingWithdrawals);

        targetLiquidityDelta = currentArmLiquidity - SafeCast.toInt256(targetArmLiquidity);

        address activeMarketMem = activeMarket;

        if (targetLiquidityDelta > allocateThreshold) {
            uint256 depositAmount = SafeCast.toUint256(targetLiquidityDelta);

            IERC20(liquidityAsset).approve(activeMarketMem, depositAmount);
            IERC4626(activeMarketMem).deposit(depositAmount, address(this));

            actualLiquidityDelta = SafeCast.toInt256(depositAmount);
        } else if (targetLiquidityDelta < 0) {
            uint256 availableMarketAssets = IERC4626(activeMarketMem).maxWithdraw(address(this));
            uint256 desiredWithdrawAmount = SafeCast.toUint256(-targetLiquidityDelta);

            if (availableMarketAssets < desiredWithdrawAmount) {
                uint256 shares = IERC4626(activeMarketMem).maxRedeem(address(this));
                if (shares <= minSharesToRedeem) return (targetLiquidityDelta, 0);
                uint256 redeemedAssets = IERC4626(activeMarketMem).redeem(shares, address(this), address(this));
                actualLiquidityDelta = -SafeCast.toInt256(redeemedAssets);
            } else {
                IERC4626(activeMarketMem).withdraw(desiredWithdrawAmount, address(this), address(this));
                actualLiquidityDelta = -SafeCast.toInt256(desiredWithdrawAmount);
            }
        }

        emit Allocated(activeMarketMem, targetLiquidityDelta, actualLiquidityDelta);
    }

    function setCapManager(address _capManager, address caller) external onlyOwner(caller) {
        capManager = _capManager;

        emit CapManagerUpdated(_capManager);
    }

    function setARMBuffer(uint256 _armBuffer, address caller) external onlyOperatorOrOwner(caller) {
        require(_armBuffer <= 1e18);
        armBuffer = _armBuffer;

        emit ARMBufferUpdated(_armBuffer);
    }

    function pause(address caller) external onlyOperatorOrOwner(caller) {
        paused = true;
        emit Paused(caller);
    }

    function unpause(address caller) external onlyOwner(caller) {
        paused = false;
        emit Unpaused(caller);
    }
}