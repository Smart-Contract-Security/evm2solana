// SPDX-License-Identifier: AGPL-3.0-only
pragma solidity ^0.8.0;

import {FixedPointMathLib} from "@solmate/utils/FixedPointMathLib.sol";
import {ERC20} from "@solmate/tokens/ERC20.sol";
import {NestShareOFT} from "contracts/NestShareOFT.sol";
import {Errors} from "contracts/types/Errors.sol";
import {NestVaultCoreValidationLogic} from "contracts/libraries/nest-vault/NestVaultCoreValidationLogic.sol";
import {NestVaultAccountingLogic} from "contracts/libraries/nest-vault/NestVaultAccountingLogic.sol";
import {NestVaultCoreTypes} from "contracts/libraries/nest-vault/NestVaultCoreTypes.sol";
import {NestVaultTransferLogic} from "contracts/libraries/nest-vault/NestVaultTransferLogic.sol";
import {Math} from "@openzeppelin/contracts/utils/math/Math.sol";
import {NestHubAccountant} from "contracts/accountant/NestHubAccountant.sol";

/// @title  NestVaultRedeemLogic
/// @notice Library containing redeem-related logic for NestVaultCore
/// @author plumenetwork
library NestVaultRedeemLogic {
    using FixedPointMathLib for uint256;
    using NestVaultCoreValidationLogic for NestVaultCoreTypes.NestVaultCoreStorage;
    using NestVaultAccountingLogic for uint256;
    using NestVaultTransferLogic for ERC20;
    using NestVaultTransferLogic for NestShareOFT;

    /*//////////////////////////////////////////////////////////////
                                EVENTS
    //////////////////////////////////////////////////////////////*/

    event RedeemFulfilled(address indexed controller, uint256 shares, uint256 assets, uint256 actualAssets);
    event RedeemUpdated(address controller, address receiver, address caller, uint256 oldShares, uint256 newShares);
    event InstantRedeem(uint256 shares, uint256 assets, uint256 postFeeAmount, address receiver);
    event Withdraw(
        address indexed caller, address indexed receiver, address indexed controller, uint256 assets, uint256 shares
    );
    event RedeemRequest(
        address indexed controller, address indexed owner, uint256 indexed requestId, address sender, uint256 shares
    );

    /*//////////////////////////////////////////////////////////////
                          EXECUTE FUNCTIONS
    //////////////////////////////////////////////////////////////*/

    function executeRequestRedeem(
        NestVaultCoreTypes.NestVaultCoreStorage storage $,
        uint256 _shares,
        address _controller,
        address _owner,
        address _caller,
        ERC20 shareToken
    ) external returns (uint256 requestId) {
        $.validateRequestRedeem(_shares, _controller, _owner, _caller, shareToken);

        uint256 _currentPendingShares = $.pendingRedeem[_controller].shares;
        $.pendingRedeem[_controller].shares = _shares + _currentPendingShares;
        $.totalPendingShares = $.totalPendingShares + _shares;
        _tryUpdateTotalPendingShares($.accountant, NestHubAccountant.increaseTotalPendingShares.selector, _shares);

        emit RedeemRequest(_controller, _owner, 0, _caller, _shares);

        return 0;
    }

    function executeFulfillRedeem(
        NestVaultCoreTypes.NestVaultCoreStorage storage $,
        address _controller,
        uint256 _shares,
        NestShareOFT shareToken,
        ERC20 assetToken,
        uint256 _rate
    ) external returns (uint256 _assets) {
        uint256 _grossAssets = _shares.convertToAssets(_rate, shareToken, Math.Rounding.Floor);

        $.validateFulfillRedeem(_controller, _shares, _grossAssets);

        uint256 _amountReceived = shareToken.safeExit(assetToken, address(this), _grossAssets, _shares);

        NestVaultCoreTypes.Fee storage _feeConfig = $.fees[NestVaultCoreTypes.Fees.Redemption];
        (uint256 _netReceived, uint256 _feeAmount) =
            _amountReceived.calculatePostFeeAmounts(_feeConfig.rate, _feeConfig.flat);
        if (_netReceived == 0) revert Errors.ZeroAssets();
        if (
            _feeConfig.flat > 0
                && _feeConfig.flat.mulDivDown(NestVaultAccountingLogic.FEE_DENOMINATOR, _amountReceived)
                    > NestVaultCoreTypes.FEE_CAP
        ) {
            revert Errors.InvalidFee();
        }
        if (_feeAmount > 0) {
            $.claimableFees[NestVaultCoreTypes.Fees.Redemption] += _feeAmount;
            emit NestVaultCoreTypes.FeeAccrued(uint8(NestVaultCoreTypes.Fees.Redemption), _controller, _feeAmount);
        }

        $.pendingRedeem[_controller].shares -= _shares;
        $.totalPendingShares = $.totalPendingShares - _shares;
        $.claimableRedeem[_controller].assets += _netReceived;
        $.claimableRedeem[_controller].shares += _shares;
        _tryUpdateTotalPendingShares($.accountant, NestHubAccountant.decreaseTotalPendingShares.selector, _shares);

        emit RedeemFulfilled(_controller, _shares, _grossAssets, _netReceived);

        _assets = _netReceived;
    }

    function executeInstantRedeem(
        NestVaultCoreTypes.NestVaultCoreStorage storage $,
        uint256 _shares,
        address _receiver,
        address _owner,
        address _caller,
        NestShareOFT shareToken,
        ERC20 assetToken,
        uint256 _rate
    ) external returns (uint256 _postFeeAmount, uint256 _feeAmount) {
        $.validateInstantRedeem(_shares, _receiver, _owner, _caller, ERC20(address(shareToken)));

        uint256 _assets = _shares.convertToAssets(_rate, shareToken, Math.Rounding.Floor);
        NestVaultCoreTypes.Fee storage _feeConfig = $.fees[NestVaultCoreTypes.Fees.InstantRedemption];
        (uint256 expectedPostFeeAmount,) = _assets.calculatePostFeeAmounts(_feeConfig.rate, _feeConfig.flat);

        if (expectedPostFeeAmount == 0) revert Errors.ZeroAssets();
        uint256 amountReceived = shareToken.safeExit(assetToken, address(this), _assets, _shares);

        _postFeeAmount = assetToken.safeTransferFrom(address(this), _receiver, expectedPostFeeAmount);

        _feeAmount = amountReceived - _postFeeAmount;

        if (_feeAmount > 0) {
            assetToken.safeTransferFrom(address(this), address(shareToken), _feeAmount);
            emit NestVaultCoreTypes.FeeAccrued(uint8(NestVaultCoreTypes.Fees.InstantRedemption), _owner, _feeAmount);
        }

        emit InstantRedeem(_shares, _assets, _postFeeAmount, _receiver);

        return (_postFeeAmount, _feeAmount);
    }

    function executeUpdateRedeem(
        NestVaultCoreTypes.NestVaultCoreStorage storage $,
        uint256 _newShares,
        address _controller,
        address _receiver,
        address _caller,
        ERC20 shareToken
    ) external {
        uint256 _oldShares = $.pendingRedeem[_controller].shares;

        $.validateUpdateRedeem(_newShares, _controller, _receiver, _caller, _oldShares);

        if (_newShares == _oldShares) {
            return;
        }

        uint256 _returnAmount = _oldShares - _newShares;
        $.totalPendingShares = $.totalPendingShares - _returnAmount;
        $.pendingRedeem[_controller].shares = _newShares;
        _tryUpdateTotalPendingShares($.accountant, NestHubAccountant.decreaseTotalPendingShares.selector, _returnAmount);

        shareToken.safeTransferFrom(address(this), _receiver, _returnAmount);

        emit RedeemUpdated(_controller, _receiver, _caller, _oldShares, _newShares);
    }

    function executeWithdraw(
        NestVaultCoreTypes.NestVaultCoreStorage storage $,
        uint256 _assets,
        address _receiver,
        address _controller,
        address _caller,
        ERC20 assetToken
    ) external returns (uint256 _shares) {
        $.validateWithdraw(_assets, _receiver, _controller, _caller);

        NestVaultCoreTypes.ClaimableRedeem storage claimableRedeem = $.claimableRedeem[_controller];
        _shares = _assets.mulDivDown($.claimableRedeem[_controller].shares, $.claimableRedeem[_controller].assets);

        if (_assets == claimableRedeem.assets) {
            claimableRedeem.assets = 0;
            claimableRedeem.shares = 0;
        } else {
            if (_shares == 0) revert Errors.ERC7540ZeroPayout();
            claimableRedeem.assets -= _assets;
            claimableRedeem.shares -= _shares;
        }

        assetToken.safeTransferFrom(address(this), _receiver, _assets);

        emit Withdraw(_caller, _receiver, _controller, _assets, _shares);
    }

    function executeRedeem(
        NestVaultCoreTypes.NestVaultCoreStorage storage $,
        uint256 _shares,
        address _receiver,
        address _controller,
        address _caller,
        ERC20 assetToken
    ) external returns (uint256 _assets) {
        $.validateRedeem(_shares, _controller, _receiver, _caller);

        NestVaultCoreTypes.ClaimableRedeem storage claimableRedeem = $.claimableRedeem[_controller];

        if (_shares == claimableRedeem.shares) {
            _assets = claimableRedeem.assets;
            claimableRedeem.assets = 0;
            claimableRedeem.shares = 0;
        } else {
            _assets = _shares.mulDivDown(claimableRedeem.assets, claimableRedeem.shares);
            if (_assets == 0) revert Errors.ERC7540ZeroPayout();
            claimableRedeem.assets -= _assets;
            claimableRedeem.shares -= _shares;
        }

        assetToken.safeTransferFrom(address(this), _receiver, _assets);

        emit Withdraw(_caller, _receiver, _controller, _assets, _shares);
    }

    /*//////////////////////////////////////////////////////////////
                        INTERNAL FUNCTIONS
    //////////////////////////////////////////////////////////////*/

    function _tryUpdateTotalPendingShares(NestHubAccountant accountant, bytes4 _selector, uint256 _amount) internal {
        (bool _success, bytes memory _reason) = address(accountant).call(abi.encodeWithSelector(_selector, _amount));
        if (_success || _reason.length == 0) return;

        assembly {
            revert(add(_reason, 32), mload(_reason))
        }
    }
}