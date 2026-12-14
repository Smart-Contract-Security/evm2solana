// SPDX-License-Identifier: AGPL-3.0-only
pragma solidity ^0.8.30;

import {NestVaultCoreTypes} from "contracts/libraries/nest-vault/NestVaultCoreTypes.sol";
import {NestVaultAccountingLogic} from "contracts/libraries/nest-vault/NestVaultAccountingLogic.sol";
import {NestVaultCoreValidationLogic} from "contracts/libraries/nest-vault/NestVaultCoreValidationLogic.sol";

/// @title  NestVaultDepositLogic
/// @notice Library containing deposit-related logic for NestVaultCore
/// @author plumenetwork
/// @custom:oz-upgrades-unsafe-allow external-library-linking
library NestVaultDepositLogic {
    using NestVaultAccountingLogic for uint256;
    using NestVaultCoreValidationLogic for NestVaultCoreTypes.NestVaultCoreStorage;

    /*//////////////////////////////////////////////////////////////
                                EVENTS
    //////////////////////////////////////////////////////////////*/

    /// @dev   Emitted when a deposit is made
    /// @param caller   address The caller making the deposit
    /// @param receiver address The receiver of the shares
    /// @param assets   uint256 The assets deposited
    /// @param shares   uint256 The shares minted
    event Deposit(address indexed caller, address indexed receiver, uint256 assets, uint256 shares);

    /*//////////////////////////////////////////////////////////////
                          EXECUTE FUNCTIONS
    //////////////////////////////////////////////////////////////*/

    /// @notice Executes the deposit/enter logic including authorization check
    /// @param  $             NestVaultCoreTypes.NestVaultCoreStorage The full storage struct
    /// @param  _caller       address The caller address
    /// @param  _receiver     address The receiver address
    /// @param  _assets       uint256 Assets to deposit
    /// @param  _shares       uint256 Shares to mint
    /// @param  shareToken    address The share token address
    /// @param  assetToken    address The asset token address
    /// @param  _isAuthorized bool         Whether the caller is authorized
    function executeDeposit(
        NestVaultCoreTypes.NestVaultCoreStorage storage $,
        address _caller,
        address _receiver,
        uint256 _assets,
        uint256 _shares,
        address shareToken,
        address assetToken,
        bool _isAuthorized
    ) external {
        // All validation in one call
        $.validateDeposit(_isAuthorized, _assets, _shares);

        // Apply deposit fee (flat + percentage): deduct fee from assets before entering share token
        NestVaultCoreTypes.Fee storage feeConfig = $.fees[NestVaultCoreTypes.Fees.Deposit];
        (uint256 _netAssets, uint256 _feeAmount) = _assets.calculatePostFeeAmounts(feeConfig.rate, feeConfig.flat);
        if (_feeAmount > 0) {
            $.claimableFees[NestVaultCoreTypes.Fees.Deposit] += _feeAmount;
            emit NestVaultCoreTypes.FeeAccrued(uint8(NestVaultCoreTypes.Fees.Deposit), _receiver, _feeAmount);
        }

        emit Deposit(_caller, _receiver, _assets, _shares);
    }
}