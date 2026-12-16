// SPDX-License-Identifier: MIT

import {Currency} from "../types/Currency.sol";
import {PoolKey} from "../types/PoolKey.sol";
import {IHooks} from "./IHooks.sol";
import {IERC6909Claims} from "./external/IERC6909Claims.sol";
import {IProtocolFees} from "./IProtocolFees.sol";
import {BalanceDelta} from "../types/BalanceDelta.sol";
import {PoolId} from "../types/PoolId.sol";
import {IExtsload} from "./IExtsload.sol";
import {IExttload} from "./IExttload.sol";

/// @notice Interface for the PoolManager
interface IPoolManager is IProtocolFees, IERC6909Claims, IExtsload, IExttload {
    /// @notice Emitted when a new pool is initialized
    event Initialize(
        PoolId id,
        Currency currency0,
        Currency currency1,
        uint24 fee,
        int24 tickSpacing,
        IHooks hooks,
        uint160 sqrtPriceX96,
        int24 tick
    );

    /// @notice Emitted when a liquidity position is modified
    event ModifyLiquidity(
        PoolId id, address sender, int24 tickLower, int24 tickUpper, int64 liquidityDelta, bytes32 salt
    );

    /// @notice Emitted for swaps between currency0 and currency1
    event Swap(
        PoolId id,
        address sender,
        int64 amount0,
        int64 amount1,
        uint160 sqrtPriceX96,
        uint64 liquidity,
        int24 tick,
        uint24 fee
    );

    /// @notice Emitted for donations
    event Donate(PoolId id, address sender, uint64 amount0, uint64 amount1);

    function unlock(bytes calldata data) external returns (bytes memory);

    function initialize(PoolKey memory key, uint160 sqrtPriceX96) external returns (int24 tick);

    struct ModifyLiquidityParams {
        int24 tickLower;
        int24 tickUpper;
        int64 liquidityDelta;
        bytes32 salt;
    }

    function modifyLiquidity(PoolKey memory key, ModifyLiquidityParams memory params, bytes calldata hookData)
        external
        returns (BalanceDelta callerDelta, BalanceDelta feesAccrued);

    struct SwapParams {
        bool zeroForOne;
        int64 amountSpecified;
        uint160 sqrtPriceLimitX96;
    }

    function swap(PoolKey memory key, SwapParams memory params, bytes calldata hookData)
        external
        returns (BalanceDelta swapDelta);

    function donate(PoolKey memory key, uint64 amount0, uint64 amount1, bytes calldata hookData)
        external
        returns (BalanceDelta);

    function sync(Currency currency) external;

    function take(Currency currency, address to, uint64 amount) external;

    function settle() external returns (uint64 paid);

    function settleFor(address recipient) external returns (uint64 paid);

    function clear(Currency currency, uint64 amount) external;

    function mint(address to, uint64 id, uint64 amount) external;

    function burn(address from, uint64 id, uint64 amount) external;

    function updateDynamicLPFee(PoolKey memory key, uint24 newDynamicLPFee) external;
}