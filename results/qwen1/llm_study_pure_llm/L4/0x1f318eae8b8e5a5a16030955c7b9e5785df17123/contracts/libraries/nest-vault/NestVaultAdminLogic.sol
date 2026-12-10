// SPDX-License-Identifier: AGPL-3.0-only
pragma solidity ^0.8.30;

interface ERC20 {
    function transferFrom(address from, address to, uint256 amount) external returns (bool);
}

interface NestHubAccountant {}

interface OperatorRegistry {}

library NestVaultCoreTypes {
    enum Fees {
        DEPOSIT,
        WITHDRAW,
        MANAGEMENT,
        PERFORMANCE
    }

    struct Fee {
        uint256 rate;
        uint256 flat;
    }

    struct NestVaultCoreStorage {
        OperatorRegistry operatorRegistry;
        NestHubAccountant accountant;
        mapping(Fees => Fee) fees;
        mapping(Fees => Fee) maxFees;
        mapping(Fees => uint256) claimableFees;
    }
}

library NestVaultCoreValidationLogic {
    function validateOperatorRegistry(NestVaultCoreTypes.NestVaultCoreStorage storage $, address _registry) internal view {}
    function validateSetAccountant(NestVaultCoreTypes.NestVaultCoreStorage storage $, address _accountant, ERC20 _asset) internal view {}
    function validateSetFee(NestVaultCoreTypes.NestVaultCoreStorage storage $, NestVaultCoreTypes.Fees _f, NestVaultCoreTypes.Fee memory _fee) internal view {}
    function validateSetMaxFee(NestVaultCoreTypes.NestVaultCoreStorage storage $, NestVaultCoreTypes.Fees _f, NestVaultCoreTypes.Fee memory _maxFee) internal view {}
    function validateClaimFee(NestVaultCoreTypes.NestVaultCoreStorage storage $, NestVaultCoreTypes.Fees _f, address _receiver) internal view {}
}

library NestVaultTransferLogic {
    function safeTransferFrom(ERC20 token, address from, address to, uint256 amount) internal {
        require(token.transferFrom(from, to, amount), "TRANSFER_FAILED");
    }
}

/// @title  NestVaultAdminLogic
/// @notice Library containing admin-related logic for NestVaultCore
/// @author plumenetwork
/// @custom:oz-upgrades-unsafe-allow external-library-linking
library NestVaultAdminLogic {
    using NestVaultCoreValidationLogic for NestVaultCoreTypes.NestVaultCoreStorage;
    using NestVaultTransferLogic for ERC20;

    /*//////////////////////////////////////////////////////////////
                                EVENTS
    //////////////////////////////////////////////////////////////*/

    /// @dev    Emitted when the fee configuration for a fee type is updated
    event SetFee(NestVaultCoreTypes.Fees indexed f, NestVaultCoreTypes.Fee oldFee, NestVaultCoreTypes.Fee fee);

    /// @dev    Emitted when the maximum fee cap for a fee type is updated
    event SetMaxFee(NestVaultCoreTypes.Fees indexed f, NestVaultCoreTypes.Fee oldMaxFee, NestVaultCoreTypes.Fee maxFee);

    /// @notice Emitted when the operator registry address is updated.
    event OperatorRegistryUpdated(address indexed oldOperatorRegistry, address indexed newOperatorRegistry);

    /// @notice Emitted when accountant address is updated.
    event SetAccountant(address indexed oldAccountant, address indexed newAccountant);

    /// @notice Emitted when fees are claimed
    event FeeClaimed(NestVaultCoreTypes.Fees indexed f, address indexed receiver, uint256 amount);

    /*//////////////////////////////////////////////////////////////
                          EXECUTE FUNCTIONS
    //////////////////////////////////////////////////////////////*/

    /// @notice Sets the operator registry used for global operator approvals
    function executeSetOperatorRegistry(NestVaultCoreTypes.NestVaultCoreStorage storage $, address _registry) public {
        address oldOperatorRegistry = address($.operatorRegistry);
        $.validateOperatorRegistry(_registry);
        $.operatorRegistry = OperatorRegistry(_registry);

        emit OperatorRegistryUpdated(oldOperatorRegistry, _registry);
    }

    /// @notice Executes accountant update with compatibility checks
    function executeSetAccountant(NestVaultCoreTypes.NestVaultCoreStorage storage $, address _accountant, ERC20 _asset)
        public
    {
        $.validateSetAccountant(_accountant, _asset);

        address _oldAccountant = address($.accountant);
        $.accountant = NestHubAccountant(_accountant);

        emit SetAccountant(_oldAccountant, _accountant);
    }

    /// @notice Executes fee configuration update for a fee type
    function executeSetFee(
        NestVaultCoreTypes.NestVaultCoreStorage storage $,
        NestVaultCoreTypes.Fees _f,
        NestVaultCoreTypes.Fee memory _fee
    ) public {
        $.validateSetFee(_f, _fee);

        NestVaultCoreTypes.Fee memory _oldFee = NestVaultCoreTypes.Fee({rate: $.fees[_f].rate, flat: $.fees[_f].flat});
        $.fees[_f].rate = _fee.rate;
        $.fees[_f].flat = _fee.flat;

        emit SetFee(_f, _oldFee, _fee);
    }

    /// @notice Executes max fee configuration update for a fee type
    function executeSetMaxFee(
        NestVaultCoreTypes.NestVaultCoreStorage storage $,
        NestVaultCoreTypes.Fees _f,
        NestVaultCoreTypes.Fee memory _maxFee
    ) public {
        $.validateSetMaxFee(_f, _maxFee);

        NestVaultCoreTypes.Fee memory _oldMaxFee =
            NestVaultCoreTypes.Fee({rate: $.maxFees[_f].rate, flat: $.maxFees[_f].flat});
        $.maxFees[_f].rate = _maxFee.rate;
        $.maxFees[_f].flat = _maxFee.flat;

        emit SetMaxFee(_f, _oldMaxFee, _maxFee);
    }

    /// @notice Claims accrued fees for a given fee type to a receiver
    function executeClaimFee(
        NestVaultCoreTypes.NestVaultCoreStorage storage $,
        NestVaultCoreTypes.Fees _f,
        address _receiver,
        ERC20 _assetToken
    ) public returns (uint256 _feeAmount) {
        $.validateClaimFee(_f, _receiver);

        _feeAmount = $.claimableFees[_f];
        $.claimableFees[_f] = 0;
        _assetToken.safeTransferFrom(address(this), _receiver, _feeAmount);

        emit FeeClaimed(_f, _receiver, _feeAmount);
    }
}