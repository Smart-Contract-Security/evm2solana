// SPDX-License-Identifier: AGPL-3.0-only
pragma solidity ^0.8.0;

interface IERC20 {
    function transferFrom(address from, address to, uint256 amount) external returns (bool);
}

library NestVaultCoreTypes {
    enum Fees {
        DEPOSIT,
        WITHDRAW,
        PERFORMANCE,
        MANAGEMENT
    }

    struct Fee {
        uint256 rate;
        uint256 flat;
    }

    struct NestVaultCoreStorage {
        address operatorRegistry;
        address accountant;
        mapping(Fees => Fee) fees;
        mapping(Fees => Fee) maxFees;
        mapping(Fees => uint256) claimableFees;
    }
}

library NestVaultCoreValidationLogic {
    using NestVaultCoreValidationLogic for NestVaultCoreTypes.NestVaultCoreStorage;

    function validateOperatorRegistry(NestVaultCoreTypes.NestVaultCoreStorage storage $, address _registry) internal view {}
    function validateSetAccountant(NestVaultCoreTypes.NestVaultCoreStorage storage $, address _accountant, address _asset) internal view {}
    function validateSetFee(NestVaultCoreTypes.NestVaultCoreStorage storage $, NestVaultCoreTypes.Fees _f, NestVaultCoreTypes.Fee memory _fee) internal view {}
    function validateSetMaxFee(NestVaultCoreTypes.NestVaultCoreStorage storage $, NestVaultCoreTypes.Fees _f, NestVaultCoreTypes.Fee memory _maxFee) internal view {}
    function validateClaimFee(NestVaultCoreTypes.NestVaultCoreStorage storage $, NestVaultCoreTypes.Fees _f, address _receiver) internal view {}
}

library NestVaultTransferLogic {
    function safeTransferFrom(address token, address from, address to, uint256 amount) internal {
        require(IERC20(token).transferFrom(from, to, amount), "TRANSFER_FAILED");
    }
}

/// @title  NestVaultAdminLogic
/// @notice Library containing admin-related logic for NestVaultCore
/// @author plumenetwork
library NestVaultAdminLogic {
    using NestVaultCoreValidationLogic for NestVaultCoreTypes.NestVaultCoreStorage;

    event SetFee(NestVaultCoreTypes.Fees indexed f, NestVaultCoreTypes.Fee oldFee, NestVaultCoreTypes.Fee fee);
    event SetMaxFee(NestVaultCoreTypes.Fees indexed f, NestVaultCoreTypes.Fee oldMaxFee, NestVaultCoreTypes.Fee maxFee);
    event OperatorRegistryUpdated(address indexed oldOperatorRegistry, address indexed newOperatorRegistry);
    event SetAccountant(address indexed oldAccountant, address indexed newAccountant);
    event FeeClaimed(NestVaultCoreTypes.Fees indexed f, address indexed receiver, uint256 amount);

    function executeSetOperatorRegistry(NestVaultCoreTypes.NestVaultCoreStorage storage $, address _registry) public {
        address oldOperatorRegistry = $.operatorRegistry;
        $.validateOperatorRegistry(_registry);
        $.operatorRegistry = _registry;

        emit OperatorRegistryUpdated(oldOperatorRegistry, _registry);
    }

    function executeSetAccountant(NestVaultCoreTypes.NestVaultCoreStorage storage $, address _accountant, address _asset)
        public
    {
        $.validateSetAccountant(_accountant, _asset);

        address _oldAccountant = $.accountant;
        $.accountant = _accountant;

        emit SetAccountant(_oldAccountant, _accountant);
    }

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

    function executeClaimFee(
        NestVaultCoreTypes.NestVaultCoreStorage storage $,
        NestVaultCoreTypes.Fees _f,
        address _receiver,
        address _assetToken
    ) public returns (uint256 _feeAmount) {
        $.validateClaimFee(_f, _receiver);

        _feeAmount = $.claimableFees[_f];
        $.claimableFees[_f] = 0;
        NestVaultTransferLogic.safeTransferFrom(_assetToken, address(this), _receiver, _feeAmount);

        emit FeeClaimed(_f, _receiver, _feeAmount);
    }
}