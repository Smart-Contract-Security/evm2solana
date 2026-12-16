contract LiquidityMath {
    function addDelta(uint64 x, int64 y) internal pure returns (uint64 z) {
        if (y >= 0) {
            z = x + uint64(y);
            require(z >= x);
        } else {
            uint64 absY = uint64(-y);
            require(x >= absY);
            z = x - absY;
        }
    }
}