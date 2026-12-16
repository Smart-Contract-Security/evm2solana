// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

interface IERC20 {
    function transfer(address to, uint256 amount) external returns (bool);
    function transferFrom(address from, address to, uint256 amount) external returns (bool);
    function approve(address spender, uint256 amount) external returns (bool);
    function balanceOf(address account) external view returns (uint256);
}

interface IAccessController {
    function TREASURY_MANAGER_ROLE() external view returns (bytes32);
    function PARAM_MANAGER_ROLE() external view returns (bytes32);
    function ROUTER_ROLE() external view returns (bytes32);
    function hasRole(bytes32 role, address account) external view returns (bool);
}

interface IAssetRegistry {}

interface IVault {
    function asset() external view returns (address);
    function seedInventory(uint256 amount) external;
    function withdrawInventory(uint256 amount, address to) external;
}

interface ISwapRouter {
    struct ExactInputParams {
        bytes path;
        address recipient;
        uint256 amountIn;
        uint256 amountOutMinimum;
    }
    function exactInput(ExactInputParams calldata params) external returns (uint256 amountOut);
}

interface IERC20Burnable {
    function burn(uint256 amount) external;
}

library Errors {
    error NotAuthorized();
    error OnlyRouter();
    error ZeroAddress();
    error InvalidParam();
    error ZeroAmount();
    error InsufficientExcess();
}

@program_id("Treasury111111111111111111111111111111111111")
contract Treasury {
    uint256 public constant BPS_DENOM = 10_000;

    @account({isSigner: false, isWritable: false})
    IAccessController public access;

    @account({isSigner: false, isWritable: false})
    IAssetRegistry public registry;

    @account({isSigner: false, isWritable: false})
    address public houseToken;

    @account({isSigner: false, isWritable: false})
    ISwapRouter public swapRouter;

    uint16 public buybackBps = 10_000;

    mapping(address => bytes) public buybackPath;
    mapping(address => uint256) public pendingBuyback;
    uint256 public totalHouseBurned;

    bool private _reentrancyGuard;

    event ProtocolFeeReceived(address indexed token, uint256 amount, uint256 toBuyback, address from);
    event BuybackExecuted(address indexed stable, uint256 stableIn, uint256 houseBurned, address indexed caller);
    event FundsWithdrawn(address indexed token, address indexed to, uint256 amount);
    event InventorySeeded(address indexed vault, uint256 amount);
    event InventoryPulled(address indexed vault, uint256 amount);
    event BuybackBpsUpdated(uint16 newBps);
    event BuybackPathUpdated(address indexed stable, bytes path);
    event SwapRouterUpdated(address newRouter);
    event HouseTokenSet(address house);

    modifier nonReentrant() {
        require(!_reentrancyGuard, "ReentrancyGuard: reentrant call");
        _reentrancyGuard = true;
        _;
        _reentrancyGuard = false;
    }

    modifier onlyTreasury() {
        if (!access.hasRole(access.TREASURY_MANAGER_ROLE(), msg.sender)) revert Errors.NotAuthorized();
        _;
    }

    modifier onlyParam() {
        if (!access.hasRole(access.PARAM_MANAGER_ROLE(), msg.sender)) revert Errors.NotAuthorized();
        _;
    }

    modifier onlyRouter() {
        if (!access.hasRole(access.ROUTER_ROLE(), msg.sender)) revert Errors.OnlyRouter();
        _;
    }

    constructor(@account({isSigner: false, isWritable: false}) address access_, @account({isSigner: false, isWritable: false}) address registry_) {
        if (access_ == address(0) || registry_ == address(0)) revert Errors.ZeroAddress();
        access = IAccessController(access_);
        registry = IAssetRegistry(registry_);
    }

    function setHouseToken(address house) external onlyParam {
        if (house == address(0)) revert Errors.ZeroAddress();
        if (houseToken != address(0)) revert Errors.InvalidParam();
        houseToken = house;
        emit HouseTokenSet(house);
    }

    function setSwapRouter(address router) external onlyParam {
        if (router == address(0)) revert Errors.ZeroAddress();
        swapRouter = ISwapRouter(router);
        emit SwapRouterUpdated(router);
    }

    function setBuybackBps(uint16 newBps) external onlyParam {
        if (newBps > BPS_DENOM) revert Errors.InvalidParam();
        buybackBps = newBps;
        emit BuybackBpsUpdated(newBps);
    }

    function setBuybackPath(address stable, bytes calldata path) external onlyParam {
        if (stable == address(0)) revert Errors.ZeroAddress();
        if (path.length == 0) revert Errors.InvalidParam();
        buybackPath[stable] = path;
        emit BuybackPathUpdated(stable, path);
    }

    function receiveProtocolFee(@account({isSigner: false, isWritable: true}) address token, uint256 amount, address from) external onlyRouter {
        if (amount == 0) return;
        IERC20(token).transferFrom(from, address(this), amount);
        uint256 toBuyback = (amount * buybackBps) / BPS_DENOM;
        if (toBuyback > 0) {
            pendingBuyback[token] = pendingBuyback[token] + toBuyback;
        }
        emit ProtocolFeeReceived(token, amount, toBuyback, from);
    }

    function executeBuyback(@account({isSigner: false, isWritable: true}) address stable, uint256 amountIn, uint256 minHouseOut)
        external
        nonReentrant
        returns (uint256 houseBurned)
    {
        if (houseToken == address(0) || address(swapRouter) == address(0)) revert Errors.InvalidParam();
        bytes memory path = buybackPath[stable];
        if (path.length == 0) revert Errors.InvalidParam();

        uint256 pending = pendingBuyback[stable];
        if (pending == 0) revert Errors.ZeroAmount();
        if (amountIn == 0 || amountIn > pending) amountIn = pending;

        pendingBuyback[stable] = pending - amountIn;

        IERC20(stable).approve(address(swapRouter), amountIn);
        ISwapRouter.ExactInputParams memory params = ISwapRouter.ExactInputParams({
            path: path,
            recipient: address(this),
            amountIn: amountIn,
            amountOutMinimum: minHouseOut
        });
        houseBurned = swapRouter.exactInput(params);

        if (houseBurned > 0) {
            IERC20Burnable(houseToken).burn(houseBurned);
            totalHouseBurned = totalHouseBurned + houseBurned;
        }
        emit BuybackExecuted(stable, amountIn, houseBurned, msg.sender);
    }

    function withdraw(@account({isSigner: false, isWritable: true}) address token, address to, uint256 amount) external onlyTreasury nonReentrant {
        if (to == address(0)) revert Errors.ZeroAddress();
        uint256 bal = IERC20(token).balanceOf(address(this));
        uint256 free = bal > pendingBuyback[token] ? bal - pendingBuyback[token] : 0;
        if (amount > free) revert Errors.InsufficientExcess();
        IERC20(token).transfer(to, amount);
        emit FundsWithdrawn(token, to, amount);
    }

    function seedVaultInventory(@account({isSigner: false, isWritable: true}) address vault, uint256 amount) external onlyTreasury nonReentrant {
        IVault v = IVault(vault);
        address assetAddr = v.asset();
        uint256 bal = IERC20(assetAddr).balanceOf(address(this));
        uint256 free = bal > pendingBuyback[assetAddr] ? bal - pendingBuyback[assetAddr] : 0;
        if (amount > free) revert Errors.InsufficientExcess();
        IERC20(assetAddr).approve(vault, amount);
        v.seedInventory(amount);
        emit InventorySeeded(vault, amount);
    }

    function pullVaultInventory(@account({isSigner: false, isWritable: true}) address vault, uint256 amount) external onlyTreasury nonReentrant {
        IVault(vault).withdrawInventory(amount, address(this));
        emit InventoryPulled(vault, amount);
    }

    function balance(address token) external view returns (uint256) {
        return IERC20(token).balanceOf(address(this));
    }

    function freeBalance(address token) external view returns (uint256) {
        uint256 bal = IERC20(token).balanceOf(address(this));
        return bal > pendingBuyback[token] ? bal - pendingBuyback[token] : 0;
    }
}