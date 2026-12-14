// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// @title Decimal + NAV conversion (Cobo `CoboFundToken` / oracle 1e18 NAV)
library FundConvert {
    uint256 internal constant PRECISION = 1e18;

    function assetToShares(uint256 assetAmount, uint256 nav, uint8 assetDecimals, uint8 shareDecimals)
        internal
        pure
        returns (uint256 shareAmount)
    {
        uint256 assetScale = 10 ** uint256(assetDecimals);
        uint256 shareScale = 10 ** uint256(shareDecimals);
        shareAmount = mulDiv(assetAmount * shareScale, PRECISION, nav * assetScale);
    }

    function sharesToAsset(uint256 shareAmount, uint256 nav, uint8 assetDecimals, uint8 shareDecimals)
        internal
        pure
        returns (uint256 assetAmount)
    {
        uint256 assetScale = 10 ** uint256(assetDecimals);
        uint256 shareScale = 10 ** uint256(shareDecimals);
        assetAmount = mulDiv(shareAmount * nav, assetScale, shareScale * PRECISION);
    }

    // Full precision multiplication and division (equivalent to OpenZeppelin's Math.mulDiv)
    function mulDiv(uint256 x, uint256 y, uint256 denominator) internal pure returns (uint256 result) {
        // 512-bit multiply [prod1 prod0] = x * y
        uint256 prod0;
        uint256 prod1;
        assembly {
            let mm := mulmod(x, y, not(0))
            prod0 := mul(x, y)
            prod1 := sub(sub(mm, prod0), lt(mm, prod0))
        }

        // Handle non-overflow cases, 256 by 256 division
        if (prod1 == 0) {
            require(denominator > 0);
            assembly {
                result := div(prod0, denominator)
            }
            return result;
        }

        // Make sure the result is less than 2^256. Also prevents denominator == 0
        require(denominator > prod1);

        // 512 by 256 division
        uint256 remainder;
        assembly {
            remainder := mulmod(x, y, denominator)
            prod1 := sub(prod1, gt(remainder, prod0))
            prod0 := sub(prod0, remainder)
        }

        // Factor powers of two out of denominator
        uint256 twos = denominator & (~denominator + 1);
        assembly {
            denominator := div(denominator, twos)
            prod0 := div(prod0, twos)
            twos := add(div(sub(0, twos), twos), 1)
        }
        prod0 |= prod1 * twos;

        // Invert denominator mod 2^256
        uint256 inverse = (3 * denominator) ^ 2;
        inverse *= 2 - denominator * inverse;
        inverse *= 2 - denominator * inverse;
        inverse *= 2 - denominator * inverse;
        inverse *= 2 - denominator * inverse;
        inverse *= 2 - denominator * inverse;
        inverse *= 2 - denominator * inverse;

        // Use Newton-Raphson iteration to improve the precision
        result = prod0 * inverse;
        return result;
    }
}