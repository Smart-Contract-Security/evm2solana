// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// @title Decimal + NAV conversion (Cobo `CoboFundToken` / oracle 1e18 NAV)
library FundConvert {
    uint256 internal constant PRECISION = 1e18;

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

        ///////////////////////////////////////////////
        // 512 by 256 division.
        ///////////////////////////////////////////////

        // Make division exact by subtracting the remainder from [prod1 prod0]
        // Compute remainder using mulmod
        uint256 remainder;
        assembly {
            remainder := mulmod(x, y, denominator)
        }
        // Subtract 256 bit number from 512 bit number
        assembly {
            prod1 := sub(prod1, gt(remainder, prod0))
            prod0 := sub(prod0, remainder)
        }

        // Factor powers of two out of denominator
        // Compute largest power of two divisor of denominator.
        // Always >= 1.
        uint256 twos = (0 - denominator) & denominator;
        // Divide denominator by power of two
        assembly {
            denominator := div(denominator, twos)
        }

        // Divide [prod1 prod0] by the factors of two
        assembly {
            prod0 := div(prod0, twos)
        }
        // Shift in bits from prod1 into prod0. For this we need
        // to flip `twos` such that it is 2**256 / twos.
        // If twos is zero, then it becomes one
        assembly {
            twos := add(div(sub(0, twos), twos), 1)
        }
        prod0 |= prod1 * twos;

        // Invert denominator mod 2^256. Now that denominator is an odd number, it has an inverse modulo 2^256 such
        // that denominator * inv = 1 mod 2^256. Compute the inverse by starting with a seed that is correct for
        // four bits. That is, denominator * inv = 1 mod 2^4
        uint256 inv = (3 * denominator) ^ 2;

        // Now use Newton-Raphson iteration to improve the precision. Thanks to Hensel's lifting lemma, this also works
        // in modular arithmetic, doubling the correct bits in each step.
        inv *= 2 - denominator * inv; // inverse mod 2^8
        inv *= 2 - denominator * inv; // inverse mod 2^16
        inv *= 2 - denominator * inv; // inverse mod 2^32
        inv *= 2 - denominator * inv; // inverse mod 2^64
        inv *= 2 - denominator * inv; // inverse mod 2^128
        inv *= 2 - denominator * inv; // inverse mod 2^256

        // Because the division is now exact we can divide by multiplying with the modular inverse of denominator.
        // This will give us the correct result modulo 2^256. Since the preconditions guarantee that the outcome is
        // less than 2^256, this is the final result. We don't need to compute the high bits of the result and prod1
        // is no longer required.
        result = prod0 * inv;
        return result;
    }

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
}