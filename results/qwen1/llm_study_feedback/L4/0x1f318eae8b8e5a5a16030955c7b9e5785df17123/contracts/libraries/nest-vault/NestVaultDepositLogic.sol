// SPDX-License-Identifier: AGPL-3.0-only
pragma solidity ^0.8.0;

interface IERC20 {
    function totalSupply() external view returns (uint256);
    function balanceOf(address account) external view returns (uint256);
    function transfer(address to, uint256 amount) external returns (bool);
    function allowance(address owner, address spender) external view returns (uint256);
    function approve(address spender, uint256 amount) external returns (bool);
    function transferFrom(address from, address to, uint256 amount) external returns (bool);
}

interface IERC20Safe {
    function safeTransferFrom(address from, address to, uint256 amount) external;
}

interface INestShareOFT {
    function safeEnter(address assetToken, uint256 netAssets, address receiver, uint256 shares) external;
}

library SafeERC20 {
    function forceApprove(IERC20 token, address spender, uint256 value) internal {
        token.approve(spender, value);
    }
}

library NestVaultCoreTypes {
    enum Fees { Deposit, Withdraw }

    struct Fee {
        uint256 rate;
        uint256 flat;
    }

    struct NestVaultCoreStorage {
        mapping(Fees => Fee) fees;
        mapping(Fees => uint256) claimableFees;
    }

    event FeeAccrued(uint8 indexed feeType, address indexed receiver, uint256 amount);
}

library NestVaultAccountingLogic {
    using NestVaultCoreTypes for NestVaultCoreTypes.NestVaultCoreStorage;

    function calculatePostFeeAmounts(uint256 assets, uint256 rate, uint256 flat) internal pure returns (uint256 netAssets, uint256 feeAmount) {
        uint256 percentageFee = (assets * rate) / 1e18;
        feeAmount = flat + percentageFee;
        if (feeAmount > assets) {
            feeAmount = assets;
        }
        netAssets = assets - feeAmount;
    }
}

library NestVaultCoreValidationLogic {
    function validateDeposit(NestVaultCoreTypes.NestVaultCoreStorage storage $, bool isAuthorized, uint256 assets, uint256 shares) internal view {
        require(isAuthorized, "Not authorized");
        require(assets > 0, "Zero assets");
        require(shares > 0, "Zero shares");
    }
}

library NestVaultTransferLogic {
    function safeTransferFrom(address token, address from, address to, uint256 amount) internal {
        IERC20Safe(token).safeTransferFrom(from, to, amount);
    }

    function safeEnter(address shareToken, address assetToken, uint256 netAssets, address receiver, uint256 shares) internal {
        INestShareOFT(shareToken).safeEnter(assetToken, netAssets, receiver, shares);
    }
}

/// @title  NestVaultDepositLogic
/// @notice Library containing deposit-related logic for NestVaultCore
/// @author plumenetwork
@program_id("NestVau1tDepositLogi1111111111111111111111111")
contract NestVaultDepositLogic {
    using NestVaultAccountingLogic for uint256;
    using NestVaultCoreValidationLogic for NestVaultCoreTypes.NestVaultCoreStorage;
    using NestVaultTransferLogic for address;

    NestVaultCoreTypes.NestVaultCoreStorage private _storage;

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
    /// @param  _caller       address The caller address
    /// @param  _receiver     address The receiver address
    /// @param  _assets       uint256 Assets to deposit
    /// @param  _shares       uint256 Shares to mint
    /// @param  shareToken    address The share token
    /// @param  assetToken    address The asset token
    /// @param  _isAuthorized bool    Whether the caller is authorized
    function executeDeposit(
        address _caller,
        address _receiver,
        uint256 _assets,
        uint256 _shares,
        address shareToken,
        address assetToken,
        bool _isAuthorized
    ) external {
        NestVaultCoreTypes.NestVaultCoreStorage storage $ = _storage;

        // All validation in one call
        $.validateDeposit(_isAuthorized, _assets, _shares);

        NestVaultTransferLogic.safeTransferFrom(assetToken, _caller, address(this), _assets);

        // Apply deposit fee (flat + percentage): deduct fee from assets before entering share token
        NestVaultCoreTypes.Fee storage feeConfig = $.fees[NestVaultCoreTypes.Fees.Deposit];
        (uint256 _netAssets, uint256 _feeAmount) = NestVaultAccountingLogic.calculatePostFeeAmounts(_assets, feeConfig.rate, feeConfig.flat);
        if (_feeAmount > 0) {
            $.claimableFees[NestVaultCoreTypes.Fees.Deposit] += _feeAmount;
            emit NestVaultCoreTypes.FeeAccrued(uint8(NestVaultCoreTypes.Fees.Deposit), _receiver, _feeAmount);
        }

        SafeERC20.forceApprove(IERC20(assetToken), shareToken, _netAssets);

        NestVaultTransferLogic.safeEnter(shareToken, assetToken, _netAssets, _receiver, _shares);

        SafeERC20.forceApprove(IERC20(assetToken), shareToken, 0);

        emit Deposit(_caller, _receiver, _assets, _shares);
    }
}