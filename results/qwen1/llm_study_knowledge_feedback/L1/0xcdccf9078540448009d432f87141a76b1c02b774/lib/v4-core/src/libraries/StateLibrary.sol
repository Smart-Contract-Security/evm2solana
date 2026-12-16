contract StateLibrary {
    bytes32 public constant POOLS_SLOT = bytes32(uint64(6));

    uint64 public constant FEE_GROWTH_GLOBAL0_OFFSET = 1;

    uint64 public constant LIQUIDITY_OFFSET = 3;

    uint64 public constant TICKS_OFFSET = 4;

    uint64 public constant TICK_BITMAP_OFFSET = 5;

    uint64 public constant POSITIONS_OFFSET = 6;

    function getSlot0(address manager, bytes32 poolId)
        internal
        view
        returns (uint160 sqrtPriceX96, int24 tick, uint24 protocolFee, uint24 lpFee)
    {
        bytes32 stateSlot = _getPoolStateSlot(poolId);

        bytes32 data = IPoolManager(manager).extsload(stateSlot);

        uint256 d = uint256(data);
        sqrtPriceX96 = uint160(d & 0xFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFF);
        uint256 rawTick = (d >> 160) & 0xFFFFFF;
        if (rawTick & 0x800000 != 0) {
            tick = int24(int256(rawTick | 0xFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFF000000));
        } else {
            tick = int24(int256(rawTick));
        }
        protocolFee = uint24((d >> 184) & 0xFFFFFF);
        lpFee = uint24((d >> 208) & 0xFFFFFF);
    }

    function getTickInfo(address manager, bytes32 poolId, int24 tick)
        internal
        view
        returns (
            uint128 liquidityGross,
            int128 liquidityNet,
            uint256 feeGrowthOutside0X128,
            uint256 feeGrowthOutside1X128
        )
    {
        bytes32 slot = _getTickInfoSlot(poolId, tick);

        bytes32[] memory data = IPoolManager(manager).extsload(slot, 3);
        uint256 firstWord = uint256(data[0]);
        liquidityNet = int128(int256(firstWord >> 128));
        liquidityGross = uint128(firstWord);
        feeGrowthOutside0X128 = uint256(data[1]);
        feeGrowthOutside1X128 = uint256(data[2]);
    }

    function getTickLiquidity(address manager, bytes32 poolId, int24 tick)
        internal
        view
        returns (uint128 liquidityGross, int128 liquidityNet)
    {
        bytes32 slot = _getTickInfoSlot(poolId, tick);

        bytes32 value = IPoolManager(manager).extsload(slot);
        uint256 v = uint256(value);
        liquidityNet = int128(int256(v >> 128));
        liquidityGross = uint128(v);
    }

    function getTickFeeGrowthOutside(address manager, bytes32 poolId, int24 tick)
        internal
        view
        returns (uint256 feeGrowthOutside0X128, uint256 feeGrowthOutside1X128)
    {
        bytes32 slot = _getTickInfoSlot(poolId, tick);

        bytes32 offsetSlot = bytes32(uint256(slot) + 1);
        bytes32[] memory data = IPoolManager(manager).extsload(offsetSlot, 2);
        feeGrowthOutside0X128 = uint256(data[0]);
        feeGrowthOutside1X128 = uint256(data[1]);
    }

    function getFeeGrowthGlobals(address manager, bytes32 poolId)
        internal
        view
        returns (uint256 feeGrowthGlobal0, uint256 feeGrowthGlobal1)
    {
        bytes32 stateSlot = _getPoolStateSlot(poolId);

        bytes32 slot_feeGrowthGlobal0X128 = bytes32(uint256(stateSlot) + FEE_GROWTH_GLOBAL0_OFFSET);

        bytes32[] memory data = IPoolManager(manager).extsload(slot_feeGrowthGlobal0X128, 2);
        feeGrowthGlobal0 = uint256(data[0]);
        feeGrowthGlobal1 = uint256(data[1]);
    }

    function getLiquidity(address manager, bytes32 poolId) internal view returns (uint128 liquidity) {
        bytes32 stateSlot = _getPoolStateSlot(poolId);

        bytes32 slot = bytes32(uint256(stateSlot) + LIQUIDITY_OFFSET);

        liquidity = uint128(uint256(IPoolManager(manager).extsload(slot)));
    }

    function getTickBitmap(address manager, bytes32 poolId, int16 tick)
        internal
        view
        returns (uint256 tickBitmap)
    {
        bytes32 stateSlot = _getPoolStateSlot(poolId);

        bytes32 tickBitmapMapping = bytes32(uint256(stateSlot) + TICK_BITMAP_OFFSET);

        bytes32 slot = keccak256(abi.encodePacked(int256(tick), tickBitmapMapping));

        tickBitmap = uint256(IPoolManager(manager).extsload(slot));
    }

    function getPositionInfo(
        address manager,
        bytes32 poolId,
        address owner,
        int24 tickLower,
        int24 tickUpper,
        bytes32 salt
    ) internal view returns (uint128 liquidity, uint256 feeGrowthInside0LastX128, uint256 feeGrowthInside1LastX128) {
        bytes32 positionKey = Position.calculatePositionKey(owner, tickLower, tickUpper, salt);

        (liquidity, feeGrowthInside0LastX128, feeGrowthInside1LastX128) = getPositionInfo(manager, poolId, positionKey);
    }

    function getPositionInfo(address manager, bytes32 poolId, bytes32 positionId)
        internal
        view
        returns (uint128 liquidity, uint256 feeGrowthInside0LastX128, uint256 feeGrowthInside1LastX128)
    {
        bytes32 slot = _getPositionInfoSlot(poolId, positionId);

        bytes32[] memory data = IPoolManager(manager).extsload(slot, 3);

        liquidity = uint128(uint256(data[0]));
        feeGrowthInside0LastX128 = uint256(data[1]);
        feeGrowthInside1LastX128 = uint256(data[2]);
    }

    function getPositionLiquidity(address manager, bytes32 poolId, bytes32 positionId)
        internal
        view
        returns (uint128 liquidity)
    {
        bytes32 slot = _getPositionInfoSlot(poolId, positionId);
        liquidity = uint128(uint256(IPoolManager(manager).extsload(slot)));
    }

    function getFeeGrowthInside(address manager, bytes32 poolId, int24 tickLower, int24 tickUpper)
        internal
        view
        returns (uint256 feeGrowthInside0X128, uint256 feeGrowthInside1X128)
    {
        (uint256 feeGrowthGlobal0X128, uint256 feeGrowthGlobal1X128) = getFeeGrowthGlobals(manager, poolId);

        (uint256 lowerFeeGrowthOutside0X128, uint256 lowerFeeGrowthOutside1X128) =
            getTickFeeGrowthOutside(manager, poolId, tickLower);
        (uint256 upperFeeGrowthOutside0X128, uint256 upperFeeGrowthOutside1X128) =
            getTickFeeGrowthOutside(manager, poolId, tickUpper);
        (, int24 tickCurrent,,) = getSlot0(manager, poolId);
        unchecked {
            if (tickCurrent < tickLower) {
                feeGrowthInside0X128 = lowerFeeGrowthOutside0X128 - upperFeeGrowthOutside0X128;
                feeGrowthInside1X128 = lowerFeeGrowthOutside1X128 - upperFeeGrowthOutside1X128;
            } else if (tickCurrent >= tickUpper) {
                feeGrowthInside0X128 = upperFeeGrowthOutside0X128 - lowerFeeGrowthOutside0X128;
                feeGrowthInside1X128 = upperFeeGrowthOutside1X128 - lowerFeeGrowthOutside1X128;
            } else {
                feeGrowthInside0X128 = feeGrowthGlobal0X128 - lowerFeeGrowthOutside0X128 - upperFeeGrowthOutside0X128;
                feeGrowthInside1X128 = feeGrowthGlobal1X128 - lowerFeeGrowthOutside1X128 - upperFeeGrowthOutside1X128;
            }
        }
    }

    function _getPoolStateSlot(bytes32 poolId) internal pure returns (bytes32) {
        return keccak256(abi.encodePacked(poolId, POOLS_SLOT));
    }

    function _getTickInfoSlot(bytes32 poolId, int24 tick) internal pure returns (bytes32) {
        bytes32 stateSlot = _getPoolStateSlot(poolId);

        bytes32 ticksMappingSlot = bytes32(uint256(stateSlot) + TICKS_OFFSET);

        return keccak256(abi.encodePacked(int256(tick), ticksMappingSlot));
    }

    function _getPositionInfoSlot(bytes32 poolId, bytes32 positionId) internal pure returns (bytes32) {
        bytes32 stateSlot = _getPoolStateSlot(poolId);

        bytes32 positionMapping = bytes32(uint256(stateSlot) + POSITIONS_OFFSET);

        return keccak256(abi.encodePacked(positionId, positionMapping));
    }
}

interface IPoolManager {
    function extsload(bytes32 slot) external view returns (bytes32);
    function extsload(bytes32 slot, uint64 length) external view returns (bytes32[] memory);
}

library Position {
    function calculatePositionKey(address owner, int24 tickLower, int24 tickUpper, bytes32 salt) internal pure returns (bytes32) {
        return keccak256(abi.encodePacked(owner, tickLower, tickUpper, salt));
    }
}