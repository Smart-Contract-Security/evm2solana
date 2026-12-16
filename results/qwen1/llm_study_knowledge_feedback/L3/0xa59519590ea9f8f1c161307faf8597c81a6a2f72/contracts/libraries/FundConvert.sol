library FundConvert {
    uint64 internal constant PRECISION = 1e18;

    function mulDiv(uint64 x, uint64 y, uint64 denominator) internal pure returns (uint64) {
        uint128 product = uint128(x) * uint128(y);
        return uint64(product / uint128(denominator));
    }

    function assetToShares(uint64 assetAmount, uint64 nav, uint8 assetDecimals, uint8 shareDecimals)
        internal
        pure
        returns (uint64 shareAmount)
    {
        uint64 assetScale = uint64(10 ** uint64(assetDecimals));
        uint64 shareScale = uint64(10 ** uint64(shareDecimals));
        shareAmount = mulDiv(assetAmount * shareScale, PRECISION, nav * assetScale);
    }

    function sharesToAsset(uint64 shareAmount, uint64 nav, uint8 assetDecimals, uint8 shareDecimals)
        internal
        pure
        returns (uint64 assetAmount)
    {
        uint64 assetScale = uint64(10 ** uint64(assetDecimals));
        uint64 shareScale = uint64(10 ** uint64(shareDecimals));
        assetAmount = mulDiv(shareAmount * nav, assetScale, shareScale * PRECISION);
    }
}