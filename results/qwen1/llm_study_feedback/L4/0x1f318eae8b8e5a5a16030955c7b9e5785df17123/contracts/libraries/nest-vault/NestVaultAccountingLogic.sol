// SPDX-License-Identifier: AGPL-3.0-only
pragma solidity ^0.8.0;

library NestVaultAccountingLogic {
    uint256 internal constant FEE_DENOMINATOR = 1_000_000;

    enum Rounding {
        Floor,
        Ceil
    }

    function mulDiv(uint256 x, uint256 y, uint256 denominator, Rounding rounding) internal pure returns (uint256 result) {
        if (denominator == 0) revert();
        uint256 prod0;
        uint256 prod1;
        assembly {
            let mm := mulmod(x, y, not(0))
            prod0 := mul(x, y)
            prod1 := sub(sub(mm, prod0), lt(mm, prod0))
        }
        if (prod1 == 0) {
            assembly {
                result := div(prod0, denominator)
            }
            if (rounding == Rounding.Ceil && mulmod(x, y, denominator) > 0) {
                result += 1;
            }
            return result;
        }
        if (prod1 >= denominator) revert();
        uint256 remainder;
        assembly {
            remainder := mulmod(x, y, denominator)
        }
        if (rounding == Rounding.Ceil && remainder > 0) {
            assembly {
                prod1 := add(prod1, 1)
            }
            if (prod1 < prod0) {
                assembly {
                    prod0 := sub(prod0, 1)
                }
            } else {
                prod0 -= 1;
            }
        }
        assembly {
            prod1 := sub(prod1, gt(remainder, 0))
            prod0 := sub(prod0, remainder)
        }
        uint256 twos = denominator & (~denominator + 1);
        assembly {
            denominator := div(denominator, twos)
            prod0 := div(prod0, twos)
        }
        twos = (~twos + 1);
        assembly {
            prod0 := or(prod0, mul(prod1, twos))
        }
        uint256 inv = (3 * denominator) ^ 2;
        inv *= 2 - denominator * inv;
        inv *= 2 - denominator * inv;
        inv *= 2 - denominator * inv;
        inv *= 2 - denominator * inv;
        inv *= 2 - denominator * inv;
        inv *= 2 - denominator * inv;
        result = prod0 * inv;
        return result;
    }

    function convertToAssets(uint256 _shares, uint256 _rate, uint8 _decimals, Rounding _rounding)
        internal
        pure
        returns (uint256 _assets)
    {
        _assets = mulDiv(_shares, _rate, oneShare(_decimals), _rounding);
    }

    function convertToShares(uint256 _assets, uint256 _rate, uint8 _decimals, Rounding _rounding)
        internal
        pure
        returns (uint256 _shares)
    {
        _shares = mulDiv(_assets, oneShare(_decimals), _rate, _rounding);
    }

    function calculateFee(uint256 _assets, uint32 _feeRate, uint256 _flatFee, Rounding _rounding) internal pure returns (uint256 _fee) {
        if (_flatFee >= _assets) return _assets;
        _fee = _flatFee;
        if (_feeRate != 0) {
            _fee += mulDiv(_assets, uint256(_feeRate), FEE_DENOMINATOR, _rounding);
        }
        if (_fee > _assets) _fee = _assets;
    }

    function calculatePostFeeAmounts(uint256 _assets, uint32 _feeRate, uint256 _flatFee, Rounding _rounding)
        internal
        pure
        returns (uint256 _postFeeAmount, uint256 _feeAmount)
    {
        if (_feeRate == 0 && _flatFee == 0) return (_assets, 0);
        _feeAmount = calculateFee(_assets, _feeRate, _flatFee, _rounding);
        _postFeeAmount = _assets - _feeAmount;
    }

    function calculatePreFeeAmount(uint256 _postFeeAmount, uint32 _feeRate, uint256 _flatFee, Rounding _rounding)
        internal
        pure
        returns (uint256 _grossAmount)
    {
        if (_postFeeAmount == 0) return 0;

        uint256 _target = _postFeeAmount + _flatFee;

        if (_feeRate == 0) return _target;

        uint256 _postFeeDenominator = FEE_DENOMINATOR - uint256(_feeRate);
        _grossAmount = mulDiv(_target - 1, FEE_DENOMINATOR, _postFeeDenominator, _rounding) + 1;
    }

    function oneShare(uint8 _decimals) internal pure returns (uint256) {
        return 10 ** uint256(_decimals);
    }
}