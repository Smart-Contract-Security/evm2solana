// SPDX-License-Identifier: AGPL-3.0-only
pragma solidity ^0.8.30;

library FixedPointMathLib {
    function mulDivDown(uint256 x, uint256 y, uint256 denominator) internal pure returns (uint256 z) {
        require(denominator != 0, "division by zero");
        z = (x * y) / denominator;
    }
}

enum Rounding { Floor, Ceil }

library Math {
    Rounding constant Floor = Rounding.Floor;
}

library NestVaultCoreTypes {
    uint256 constant FEE_DENOMINATOR = 1e18;
    uint256 constant FEE_CAP = 1e18;

    enum Fees { Redemption, InstantRedemption }

    struct Fee {
        uint256 rate;
        uint256 flat;
    }

    struct PendingRedeem {
        uint256 shares;
    }

    struct ClaimableRedeem {
        uint256 assets;
        uint256 shares;
    }

    struct NestVaultCoreStorage {
        mapping(address => PendingRedeem) pendingRedeem;
        mapping(address => ClaimableRedeem) claimableRedeem;
        mapping(Fees => Fee) fees;
        mapping(Fees => uint256) claimableFees;
        uint256 totalPendingShares;
        address accountant;
    }

    event FeeAccrued(uint8 indexed feeType, address indexed controller, uint256 amount);
}

library NestVaultCoreValidationLogic {
    using NestVaultCoreTypes for NestVaultCoreTypes.NestVaultCoreStorage;

    function validateRequestRedeem(
        NestVaultCoreTypes.NestVaultCoreStorage storage $,
        uint256 _shares,
        address _controller,
        address _owner,
        address _caller,
        address shareToken
    ) internal view {}

    function validateFulfillRedeem(
        NestVaultCoreTypes.NestVaultCoreStorage storage $,
        address _controller,
        uint256 _shares,
        uint256 _grossAssets
    ) internal view {}

    function validateInstantRedeem(
        NestVaultCoreTypes.NestVaultCoreStorage storage $,
        uint256 _shares,
        address _receiver,
        address _owner,
        address _caller,
        address shareToken
    ) internal view {}

    function validateUpdateRedeem(
        NestVaultCoreTypes.NestVaultCoreStorage storage $,
        uint256 _newShares,
        address _controller,
        address _receiver,
        address _caller,
        uint256 _oldShares
    ) internal view {}

    function validateWithdraw(
        NestVaultCoreTypes.NestVaultCoreStorage storage $,
        uint256 _assets,
        address _receiver,
        address _controller,
        address _caller
    ) internal view {}

    function validateRedeem(
        NestVaultCoreTypes.NestVaultCoreStorage storage $,
        uint256 _shares,
        address _controller,
        address _receiver,
        address _caller
    ) internal view {}
}

library NestVaultAccountingLogic {
    uint256 constant FEE_DENOMINATOR = 1e18;

    function convertToAssets(
        uint256 _shares,
        uint256 _rate,
        address shareToken,
        Rounding rounding
    ) internal pure returns (uint256) {
        return FixedPointMathLib.mulDivDown(_shares, _rate, 1e18);
    }

    function calculatePostFeeAmounts(
        uint256 _amount,
        uint256 _rate,
        uint256 _flat
    ) internal pure returns (uint256 netAmount, uint256 feeAmount) {
        feeAmount = FixedPointMathLib.mulDivDown(_amount, _rate, 1e18) + _flat;
        if (feeAmount > _amount) feeAmount = _amount;
        netAmount = _amount - feeAmount;
    }
}

library NestVaultTransferLogic {
    function safeExit(
        address shareToken,
        address assetToken,
        address vault,
        uint256 assets,
        uint256 shares
    ) internal pure returns (uint256) {
        return assets;
    }

    function safeTransferFrom(
        address token,
        address from,
        address to,
        uint256 amount
    ) internal pure returns (uint256) {
        return amount;
    }
}

interface NestHubAccountant {
    function increaseTotalPendingShares(uint256 amount) external;
    function decreaseTotalPendingShares(uint256 amount) external;
}

/// @title  NestVaultRedeemLogic
/// @notice Library containing redeem-related logic for NestVaultCore
/// @author plumenetwork
library NestVaultRedeemLogic {
    using FixedPointMathLib for uint256;
    using NestVaultCoreValidationLogic for NestVaultCoreTypes.NestVaultCoreStorage;
    using NestVaultAccountingLogic for uint256;
    using NestVaultTransferLogic for address;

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
        address shareToken
    ) external returns (uint256 requestId) {
        $.validateRequestRedeem(_shares, _controller, _owner, _caller, shareToken);

        uint256 _currentPendingShares = $.pendingRedeem[_controller].shares;
        $.pendingRedeem[_controller].shares = _shares + _currentPendingShares;
        $.totalPendingShares = $.totalPendingShares + _shares;
        _tryUpdateTotalPendingShares($.accountant, true, _shares);

        emit RedeemRequest(_controller, _owner, 0, _caller, _shares);

        return 0;
    }

    function executeFulfillRedeem(
        NestVaultCoreTypes.NestVaultCoreStorage storage $,
        address _controller,
        uint256 _shares,
        address shareToken,
        address assetToken,
        uint256 _rate
    ) external returns (uint256 _assets) {
        uint256 _grossAssets = _shares.convertToAssets(_rate, shareToken, Math.Floor);

        $.validateFulfillRedeem(_controller, _shares, _grossAssets);

        uint256 _amountReceived = NestVaultTransferLogic.safeExit(shareToken, assetToken, address(this), _grossAssets, _shares);

        NestVaultCoreTypes.Fee storage _feeConfig = $.fees[NestVaultCoreTypes.Fees.Redemption];
        (uint256 _netReceived, uint256 _feeAmount) =
            _amountReceived.calculatePostFeeAmounts(_feeConfig.rate, _feeConfig.flat);
        require(_netReceived != 0, "ZeroAssets");
        if (
            _feeConfig.flat > 0
                && _feeConfig.flat.mulDivDown(NestVaultAccountingLogic.FEE_DENOMINATOR, _amountReceived)
                    > NestVaultCoreTypes.FEE_CAP
        ) {
            revert("InvalidFee");
        }
        if (_feeAmount > 0) {
            $.claimableFees[NestVaultCoreTypes.Fees.Redemption] += _feeAmount;
            emit NestVaultCoreTypes.FeeAccrued(uint8(NestVaultCoreTypes.Fees.Redemption), _controller, _feeAmount);
        }

        $.pendingRedeem[_controller].shares -= _shares;
        $.totalPendingShares = $.totalPendingShares - _shares;
        $.claimableRedeem[_controller].assets += _netReceived;
        $.claimableRedeem[_controller].shares += _shares;
        _tryUpdateTotalPendingShares($.accountant, false, _shares);

        emit RedeemFulfilled(_controller, _shares, _grossAssets, _netReceived);

        _assets = _netReceived;
    }

    function executeInstantRedeem(
        NestVaultCoreTypes.NestVaultCoreStorage storage $,
        uint256 _shares,
        address _receiver,
        address _owner,
        address _caller,
        address shareToken,
        address assetToken,
        uint256 _rate
    ) external returns (uint256 _postFeeAmount, uint256 _feeAmount) {
        $.validateInstantRedeem(_shares, _receiver, _owner, _caller, shareToken);

        uint256 _assets = _shares.convertToAssets(_rate, shareToken, Math.Floor);
        NestVaultCoreTypes.Fee storage _feeConfig = $.fees[NestVaultCoreTypes.Fees.InstantRedemption];
        (uint256 expectedPostFeeAmount,) = _assets.calculatePostFeeAmounts(_feeConfig.rate, _feeConfig.flat);

        require(expectedPostFeeAmount != 0, "ZeroAssets");
        uint256 amountReceived = NestVaultTransferLogic.safeExit(shareToken, assetToken, address(this), _assets, _shares);

        _postFeeAmount = NestVaultTransferLogic.safeTransferFrom(assetToken, address(this), _receiver, expectedPostFeeAmount);

        _feeAmount = amountReceived - _postFeeAmount;

        if (_feeAmount > 0) {
            NestVaultTransferLogic.safeTransferFrom(assetToken, address(this), shareToken, _feeAmount);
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
        address shareToken
    ) external {
        uint256 _oldShares = $.pendingRedeem[_controller].shares;

        $.validateUpdateRedeem(_newShares, _controller, _receiver, _caller, _oldShares);

        if (_newShares == _oldShares) {
            return;
        }

        uint256 _returnAmount = _oldShares - _newShares;
        $.totalPendingShares = $.totalPendingShares - _returnAmount;
        $.pendingRedeem[_controller].shares = _newShares;
        _tryUpdateTotalPendingShares($.accountant, false, _returnAmount);

        NestVaultTransferLogic.safeTransferFrom(shareToken, address(this), _receiver, _returnAmount);

        emit RedeemUpdated(_controller, _receiver, _caller, _oldShares, _newShares);
    }

    function executeWithdraw(
        NestVaultCoreTypes.NestVaultCoreStorage storage $,
        uint256 _assets,
        address _receiver,
        address _controller,
        address _caller,
        address assetToken
    ) external returns (uint256 _shares) {
        $.validateWithdraw(_assets, _receiver, _controller, _caller);

        NestVaultCoreTypes.ClaimableRedeem storage claimableRedeem = $.claimableRedeem[_controller];
        _shares = _assets.mulDivDown($.claimableRedeem[_controller].shares, $.claimableRedeem[_controller].assets);

        if (_assets == claimableRedeem.assets) {
            claimableRedeem.assets = 0;
            claimableRedeem.shares = 0;
        } else {
            require(_shares != 0, "ERC7540ZeroPayout");
            claimableRedeem.assets -= _assets;
            claimableRedeem.shares -= _shares;
        }

        NestVaultTransferLogic.safeTransferFrom(assetToken, address(this), _receiver, _assets);

        emit Withdraw(_caller, _receiver, _controller, _assets, _shares);
    }

    function executeRedeem(
        NestVaultCoreTypes.NestVaultCoreStorage storage $,
        uint256 _shares,
        address _receiver,
        address _controller,
        address _caller,
        address assetToken
    ) external returns (uint256 _assets) {
        $.validateRedeem(_shares, _controller, _receiver, _caller);

        NestVaultCoreTypes.ClaimableRedeem storage claimableRedeem = $.claimableRedeem[_controller];

        if (_shares == claimableRedeem.shares) {
            _assets = claimableRedeem.assets;
            claimableRedeem.assets = 0;
            claimableRedeem.shares = 0;
        } else {
            _assets = _shares.mulDivDown(claimableRedeem.assets, claimableRedeem.shares);
            require(_assets != 0, "ERC7540ZeroPayout");
            claimableRedeem.assets -= _assets;
            claimableRedeem.shares -= _shares;
        }

        NestVaultTransferLogic.safeTransferFrom(assetToken, address(this), _receiver, _assets);

        emit Withdraw(_caller, _receiver, _controller, _assets, _shares);
    }

    /*//////////////////////////////////////////////////////////////
                        INTERNAL FUNCTIONS
    //////////////////////////////////////////////////////////////*/

    function _tryUpdateTotalPendingShares(address accountant, bool isIncrease, uint256 _amount) internal {
        if (accountant == address(0)) return;
        bool _success;
        bytes memory _reason;
        if (isIncrease) {
            (_success, _reason) = accountant.call(abi.encodeWithSelector(NestHubAccountant.increaseTotalPendingShares.selector, _amount));
        } else {
            (_success, _reason) = accountant.call(abi.encodeWithSelector(NestHubAccountant.decreaseTotalPendingShares.selector, _amount));
        }
        if (_success || _reason.length == 0) return;

        assembly {
            revert(add(_reason, 32), mload(_reason))
        }
    }
}