contract NestVaultAccountingLogic {
    uint64 internal constant FEE_DENOMINATOR = 1_000_000;

    function mulDiv(uint64 x, uint64 y, uint64 denominator, uint8 rounding) internal pure returns (uint64) {
        uint128 prod = uint128(x) * uint128(y);
        if (rounding == 0) {
            return uint64(prod / uint128(denominator));
        } else {
            uint128 result = prod / uint128(denominator);
            if (prod % uint128(denominator) != 0) {
                result += 1;
            }
            return uint64(result);
        }
    }

    function convertToAssets(uint64 _shares, uint64 _rate, uint8 _decimals, uint8 _rounding)
        internal
        pure
        returns (uint64 _assets)
    {
        _assets = mulDiv(_shares, _rate, oneShare(_decimals), _rounding);
    }

    function convertToShares(uint64 _assets, uint64 _rate, uint8 _decimals, uint8 _rounding)
        internal
        pure
        returns (uint64 _shares)
    {
        _shares = mulDiv(_assets, oneShare(_decimals), _rate, _rounding);
    }

    function calculateFee(uint64 _assets, uint32 _feeRate, uint64 _flatFee) internal pure returns (uint64 _fee) {
        if (_flatFee >= _assets) return _assets;
        _fee = _flatFee;
        if (_feeRate != 0) {
            _fee += mulDiv(_assets, uint64(_feeRate), FEE_DENOMINATOR, 0);
        }
        if (_fee > _assets) _fee = _assets;
    }

    function calculatePostFeeAmounts(uint64 _assets, uint32 _feeRate, uint64 _flatFee)
        internal
        pure
        returns (uint64 _postFeeAmount, uint64 _feeAmount)
    {
        if (_feeRate == 0 && _flatFee == 0) return (_assets, 0);
        _feeAmount = calculateFee(_assets, _feeRate, _flatFee);
        _postFeeAmount = _assets - _feeAmount;
    }

    function calculatePreFeeAmount(uint64 _postFeeAmount, uint32 _feeRate, uint64 _flatFee)
        internal
        pure
        returns (uint64 _grossAmount)
    {
        if (_postFeeAmount == 0) return 0;

        uint64 _target = _postFeeAmount + _flatFee;

        if (_feeRate == 0) return _target;

        uint64 _postFeeDenominator = FEE_DENOMINATOR - uint64(_feeRate);
        _grossAmount = mulDiv(_target - 1, FEE_DENOMINATOR, _postFeeDenominator, 0) + 1;
    }

    function oneShare(uint8 _decimals) internal pure returns (uint64) {
        uint64 result = 1;
        for (uint8 i = 0; i < _decimals; i++) {
            result *= 10;
        }
        return result;
    }
}