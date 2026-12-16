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

abstract contract ERC20 is IERC20 {
    function safeTransferFrom(address from, address to, uint256 amount) public virtual;
}

abstract contract NestShareOFT {
    function safeEnter(ERC20 assetToken, uint256 netAssets, address receiver, uint256 shares) public virtual;
}

library SafeERC20 {
    function forceApprove(IERC20 token, address spender, uint256 value) internal {
        token.approve(spender, value);
    }
}

library NestVaultCoreTypes {
    enum Fees { Deposit, Withdraw, Performance, Management }

    struct Fee {
        uint256 rate;
        uint256 flat;
    }

    struct NestVaultCoreStorage {
        mapping(uint8 => Fee) fees;
        mapping(uint8 => uint256) claimableFees;
    }

    event FeeAccrued(uint8 indexed feeType, address indexed receiver, uint256 amount);
}

library NestVaultAccountingLogic {
    using NestVaultCoreTypes for NestVaultCoreTypes.NestVaultCoreStorage;

    function calculatePostFeeAmounts(uint256 assets, uint256 rate, uint256 flat) internal pure returns (uint256 netAssets, uint256 feeAmount) {
        feeAmount = flat + (assets * rate / 1e18);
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
    function safeTransferFrom(ERC20 token, address from, address to, uint256 amount) internal {
        token.safeTransferFrom(from, to, amount);
    }

    function safeEnter(NestShareOFT shareToken, ERC20 assetToken, uint256 netAssets, address receiver, uint256 shares) internal {
        shareToken.safeEnter(assetToken, netAssets, receiver, shares);
    }
}

/// @title  NestVaultDepositLogic
/// @notice Library containing deposit-related logic for NestVaultCore
/// @author plumenetwork
library NestVaultDepositLogic {
    using NestVaultAccountingLogic for uint256;
    using NestVaultCoreValidationLogic for NestVaultCoreTypes.NestVaultCoreStorage;
    using NestVaultTransferLogic for ERC20;
    using NestVaultTransferLogic for NestShareOFT;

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
    /// @param  shareToken    NestShareOFT The share token
    /// @param  assetToken    ERC20        The asset token
    /// @param  _isAuthorized bool         Whether the caller is authorized
    function executeDeposit(
        NestVaultCoreTypes.NestVaultCoreStorage storage $,
        address _caller,
        address _receiver,
        uint256 _assets,
        uint256 _shares,
        NestShareOFT shareToken,
        ERC20 assetToken,
        bool _isAuthorized
    ) external {
        // All validation in one call
        $.validateDeposit(_isAuthorized, _assets, _shares);

        assetToken.safeTransferFrom(_caller, address(this), _assets);

        // Apply deposit fee (flat + percentage): deduct fee from assets before entering share token
        NestVaultCoreTypes.Fee storage feeConfig = $.fees[uint8(NestVaultCoreTypes.Fees.Deposit)];
        (uint256 _netAssets, uint256 _feeAmount) = _assets.calculatePostFeeAmounts(feeConfig.rate, feeConfig.flat);
        if (_feeAmount > 0) {
            $.claimableFees[uint8(NestVaultCoreTypes.Fees.Deposit)] += _feeAmount;
            emit NestVaultCoreTypes.FeeAccrued(uint8(NestVaultCoreTypes.Fees.Deposit), _receiver, _feeAmount);
        }

        SafeERC20.forceApprove(IERC20(address(assetToken)), address(shareToken), _netAssets);

        shareToken.safeEnter(assetToken, _netAssets, _receiver, _shares);

        SafeERC20.forceApprove(IERC20(address(assetToken)), address(shareToken), 0);

        emit Deposit(_caller, _receiver, _assets, _shares);
    }
}