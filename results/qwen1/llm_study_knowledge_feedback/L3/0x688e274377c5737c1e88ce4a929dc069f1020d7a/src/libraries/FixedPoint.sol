library FixedPoint {
    uint64 internal constant WAD = 1e18;
    uint64 internal constant BPS = 10_000;
    uint64 internal constant USDC_SCALE = 1e12;

    function usdcToWad(uint64 amount) internal pure returns (uint64) {
        return amount * USDC_SCALE;
    }

    function wadToUsdc(uint64 amount) internal pure returns (uint64) {
        return amount / USDC_SCALE;
    }

    function mulDiv(uint64 x, uint64 y, uint64 denominator) internal pure returns (uint64) {
        uint128 product = uint128(x) * uint128(y);
        return uint64(product / uint128(denominator));
    }

    function bpsOf(uint64 amount, uint64 bps) internal pure returns (uint64) {
        return amount * bps / BPS;
    }
}