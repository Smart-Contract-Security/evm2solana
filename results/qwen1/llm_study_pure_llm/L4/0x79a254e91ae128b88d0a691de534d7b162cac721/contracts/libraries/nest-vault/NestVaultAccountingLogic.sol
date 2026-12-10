// SPDX-License-Identifier: AGPL-3.0-only
pragma solidity ^0.8.0;

import {NestShareOFT} from "contracts/NestShareOFT.sol";

library NestVaultAccountingLogic {
    uint256 internal constant FEE_DENOMINATOR = 1_000_000;

    function mulDivFloor(uint256 x, uint256 y, uint256 d) internal pure returns (uint256) {
        return (x * y) / d;
    }

    function mulDivCeil(uint256 x, uint256 y, uint256 d) internal pure returns (uint256) {
        uint256 prod = x * y;
        if (prod == 0) return 0;
        return (prod - 1) / d + 1;
    }

    function convertToAssets(uint256 _shares, uint256 _rate, NestShareOFT _share, bool _roundUp)
        internal
        pure
        returns (uint256 _assets)
    {
        uint256 one = oneShare(_share);
        if (_roundUp) {
            _assets = mulDivCeil(_shares, _rate, one);
        } else {
            _assets = mulDivFloor(_shares, _rate, one);
        }
    }

    function convertToShares(uint256 _assets, uint256 _rate, NestShareOFT _share, bool _roundUp)
        internal
        pure
        returns (uint256 _shares)
    {
        uint256 one = oneShare(_share);
        if (_roundUp) {
            _shares = mulDivCeil(_assets, one, _rate);
        } else {
            _shares = mulDivFloor(_assets, one, _rate);
        }
    }

    function calculateFee(uint256 _assets, uint32 _feeRate, uint256 _flatFee) internal pure returns (uint256 _fee) {
        if (_flatFee >= _assets) return _assets;
        _fee = _flatFee;
        if (_feeRate != 0) {
            _fee += mulDivFloor(_assets, uint256(_feeRate), FEE_DENOMINATOR);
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
        _grossAmount = mulDivCeil(_target, FEE_DENOMINATOR, _postFeeDenominator);
    }

    function oneShare(NestShareOFT _share) internal pure returns (uint256) {
        return 10 ** _share.decimals();
    }
}