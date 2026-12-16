// SPDX-License-Identifier: GPL-2.0-or-later
pragma solidity ^0.8.0;

type Scale is uint256;

library FixedPointMathLib {
    function fullMulDiv(uint256 x, uint256 y, uint256 d) internal pure returns (uint256) {
        require(d != 0, "division by zero");
        uint256 x0 = x & 0xFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFF;
        uint256 x1 = x >> 128;
        uint256 y0 = y & 0xFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFF;
        uint256 y1 = y >> 128;
        uint256 p00 = x0 * y0;
        uint256 p01 = x0 * y1;
        uint256 p10 = x1 * y0;
        uint256 p11 = x1 * y1;
        uint256 low = p00;
        uint256 mid = p01 + p10;
        if (mid < p01) {
            p11 += (1 << 128);
        }
        uint256 carry = mid >> 128;
        uint256 high = p11 + carry;
        mid = (mid << 128) | (low & 0xFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFF);
        if (high == 0) {
            return mid / d;
        }
        uint256 rem = 0;
        for (uint256 i = 0; i < 256; i++) {
            bool bit = false;
            if (high >= (1 << 127)) {
                bit = true;
            }
            high = (high << 1) | (mid >> 255);
            mid = mid << 1;
            rem = (rem << 1) | (bit ? 1 : 0);
            if (rem >= d) {
                rem -= d;
                mid |= 1;
            }
        }
        return mid;
    }
}

library ScaleUtils {
    uint256 internal constant PRICE_SCALE_MASK = 0x00000000000000000000000000000000ffffffffffffffffffffffffffffffff;
    uint256 internal constant MAX_EXPONENT = 38;

    function from(uint8 priceExponent, uint8 feedExponent) internal pure returns (Scale) {
        require(priceExponent <= MAX_EXPONENT && feedExponent <= MAX_EXPONENT, "PriceOracle_Overflow");
        return Scale.wrap((10 ** feedExponent << 128) | 10 ** priceExponent);
    }

    function getDirectionOrRevert(address givenBase, address base, address givenQuote, address quote)
        internal
        pure
        returns (bool)
    {
        if (givenBase == base && givenQuote == quote) return false;
        if (givenBase == quote && givenQuote == base) return true;
        revert("PriceOracle_NotSupported");
    }

    function calcScale(uint8 baseDecimals, uint8 quoteDecimals, uint8 feedDecimals) internal pure returns (Scale) {
        return from(quoteDecimals, feedDecimals + baseDecimals);
    }

    function calcOutAmount(uint256 inAmount, uint256 unitPrice, Scale scale, bool inverse)
        internal
        pure
        returns (uint256)
    {
        uint256 priceScale = Scale.unwrap(scale) & PRICE_SCALE_MASK;
        uint256 feedScale = Scale.unwrap(scale) >> 128;
        if (inverse) {
            return FixedPointMathLib.fullMulDiv(inAmount, feedScale, priceScale * unitPrice);
        } else {
            return FixedPointMathLib.fullMulDiv(inAmount, priceScale * unitPrice, feedScale);
        }
    }
}