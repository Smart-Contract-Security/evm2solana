// SPDX-License-Identifier: AGPL-3.0-only
pragma solidity ^0.8.0;

library NestVaultAccountingLogic {
    uint256 internal constant FEE_DENOMINATOR = 1_000_000;

    function mulDiv(uint256 x, uint256 y, uint256 denominator, bool roundUp) internal pure returns (uint256 result) {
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
            if (roundUp && mulmod(x, y, denominator) != 0) {
                result += 1;
            }
            return result;
        }
        if (prod1 >= denominator) revert();
        uint256 remainder;
        assembly {
            remainder := mulmod(x, y, denominator)
        }
        if (roundUp && remainder > 0) {
            assembly {
                result := add(div(sub(0, denominator), denominator), 1)
            }
            assembly {
                result := add(div(prod0, denominator), 1)
            }
            uint256 adjustedProd0 = prod0 - remainder + denominator;
            if (adjustedProd0 < prod0) {
                prod1 -= 1;
            }
            prod0 = adjustedProd0;
        } else {
            assembly {
                prod0 := sub(prod0, remainder)
            }
        }
        uint256 twos = denominator & (0 - denominator);
        assembly {
            denominator := div(denominator, twos)
        }
        assembly {
            prod0 := div(prod0, twos)
        }
        assembly {
            twos := add(div(sub(0, twos), twos), 1)
        }
        prod1 |= (prod0 * (twos));
        unchecked {
            uint256 q = 0;
            uint256 r = 0;
            if (prod1 == 0) {
                q = prod0 / denominator;
                r = prod0 % denominator;
            } else {
                q = prod0 / denominator;
                r = prod0 % denominator;
            }
            if (roundUp && r > 0) {
                q += 1;
            }
            return q;
        }
    }

    function convertToAssets(uint256 _shares, uint256 _rate, uint8 _shareDecimals, bool _roundUp)
        internal
        pure
        returns (uint256 _assets)
    {
        _assets = mulDiv(_shares, _rate, oneShare(_shareDecimals), _roundUp);
    }

    function convertToShares(uint256 _assets, uint256 _rate, uint8 _shareDecimals, bool _roundUp)
        internal
        pure
        returns (uint256 _shares)
    {
        _shares = mulDiv(_assets, oneShare(_shareDecimals), _rate, _roundUp);
    }

    function calculateFee(uint256 _assets, uint32 _feeRate, uint256 _flatFee) internal pure returns (uint256 _fee) {
        if (_flatFee >= _assets) return _assets;
        _fee = _flatFee;
        if (_feeRate != 0) {
            _fee += mulDiv(_assets, uint256(_feeRate), FEE_DENOMINATOR, false);
        }
        if (_fee > _assets) _fee = _assets;
    }

    function calculatePostFeeAmounts(uint256 _assets, uint32 _feeRate, uint256 _flatFee)
        internal
        pure
        returns (uint256 _postFeeAmount, uint256 _feeAmount)
    {
        if (_feeRate == 0 && _flatFee == 0) return (_assets, 0);
        _feeAmount = calculateFee(_assets, _feeRate, _flatFee);
        _postFeeAmount = _assets - _feeAmount;
    }

    function calculatePreFeeAmount(uint256 _postFeeAmount, uint32 _feeRate, uint256 _flatFee)
        internal
        pure
        returns (uint256 _grossAmount)
    {
        if (_postFeeAmount == 0) return 0;

        uint256 _target = _postFeeAmount + _flatFee;

        if (_feeRate == 0) return _target;

        uint256 _postFeeDenominator = FEE_DENOMINATOR - uint256(_feeRate);
        _grossAmount = mulDiv(_target - 1, FEE_DENOMINATOR, _postFeeDenominator, false) + 1;
    }

    function oneShare(uint8 _decimals) internal pure returns (uint256) {
        return 10 ** uint256(_decimals);
    }
}