// SPDX-License-Identifier: AGPL-3.0-only
pragma solidity ^0.8.0;

abstract contract ERC20 {
    function totalSupply() public view virtual returns (uint256);
    function balanceOf(address) public view virtual returns (uint256);
}

library NestVaultCoreTypes {
    uint256 constant FEE_CAP = 1e18;

    struct Fee {
        uint256 rate;
        uint256 flat;
    }

    enum Fees {
        Deposit,
        Withdraw,
        Management,
        Performance
    }

    struct RedeemRequest {
        uint256 shares;
        uint256 assets;
    }

    struct NestVaultCoreStorage {
        mapping(address => RedeemRequest) pendingRedeem;
        mapping(address => RedeemRequest) claimableRedeem;
        mapping(address => mapping(bytes32 => bool)) authorizations;
        mapping(address => mapping(address => bool)) isVaultOperator;
        mapping(Fees => Fee) fees;
        mapping(Fees => Fee) maxFees;
        mapping(Fees => uint256) claimableFees;
        OperatorRegistry operatorRegistry;
    }
}

interface IERC7540Operator {
    function isOperator(address controller, address operator) external view returns (bool);
}

contract OperatorRegistry {
    function isOperator(address controller, address operator) public view returns (bool) {
        return false;
    }
}

contract NestHubAccountant {
    function getRateInQuoteSafe(ERC20 quote) external view returns (uint256) {
        return 0;
    }
}

library Errors {
    error ZeroAddress();
    error ZeroShares();
    error NoPendingRedeem();
    error InsufficientBalance();
    error ZeroAssets();
    error InsufficientClaimable();
    error ERC7540SelfOperatorNotAllowed();
    error ERC7540Expired();
    error ERC7540UsedAuthorization();
    error Unauthorized();
    error IncompatibleAccountant();
    error InvalidFee();
    error ZeroFeesOwed();
    error ERC7540ZeroPayout();
    error IncompatibleOperatorRegistry();
    error Paused();
}

/// @title  NestVaultCoreValidationLogic
/// @notice Library containing validation logic for NestVaultCore operations
/// @author plumenetwork
library NestVaultCoreValidationLogic {
    /// @notice Validates parameters for requestRedeem operation
    function validateRequestRedeem(
        NestVaultCoreTypes.NestVaultCoreStorage storage $,
        uint256 _shares,
        address _controller,
        address _owner,
        address _caller,
        ERC20 /*shareToken*/
    ) external view {
        _validateCaller($, _owner, _caller);
        if (_controller == address(0)) {
            revert Errors.ZeroAddress();
        }
        if (_shares == 0) {
            revert Errors.ZeroShares();
        }
    }

    /// @notice Validates parameters for fulfillRedeem operation
    function validateFulfillRedeem(
        NestVaultCoreTypes.NestVaultCoreStorage storage $,
        address _controller,
        uint256 _shares,
        uint256 _assets
    ) external view {
        uint256 pendingShares = $.pendingRedeem[_controller].shares;
        if (pendingShares == 0) {
            revert Errors.NoPendingRedeem();
        }
        if (_shares > pendingShares) {
            revert Errors.InsufficientBalance();
        }
        if (_assets == 0) {
            revert Errors.ZeroAssets();
        }
    }

    /// @notice Validates parameters for instantRedeem operation
    function validateInstantRedeem(
        NestVaultCoreTypes.NestVaultCoreStorage storage $,
        uint256 _shares,
        address _receiver,
        address _owner,
        address _caller,
        ERC20 /*shareToken*/
    ) external view {
        _validateCaller($, _owner, _caller);
        if (_receiver == address(0)) {
            revert Errors.ZeroAddress();
        }
        if (_shares == 0) {
            revert Errors.ZeroShares();
        }
    }

    /// @notice Validates parameters for updateRedeem operation
    function validateUpdateRedeem(
        NestVaultCoreTypes.NestVaultCoreStorage storage $,
        uint256 _newShares,
        address _controller,
        address _receiver,
        address _caller,
        uint256 _oldShares
    ) external view {
        _validateCaller($, _controller, _caller);
        if (_receiver == address(0)) {
            revert Errors.ZeroAddress();
        }
        if (_oldShares == 0) {
            revert Errors.NoPendingRedeem();
        }
        if (_oldShares < _newShares) {
            revert Errors.InsufficientBalance();
        }
    }

    /// @notice Validates parameters for withdraw operation
    function validateWithdraw(
        NestVaultCoreTypes.NestVaultCoreStorage storage $,
        uint256 _assets,
        address _receiver,
        address _controller,
        address _caller
    ) external view {
        _validateCaller($, _controller, _caller);
        if (_receiver == address(0)) {
            revert Errors.ZeroAddress();
        }
        if (_assets == 0) {
            revert Errors.ZeroAssets();
        }
        uint256 claimableAssets = $.claimableRedeem[_controller].assets;
        if (claimableAssets < _assets) {
            revert Errors.InsufficientClaimable();
        }
    }

    /// @notice Validates parameters for redeem operation
    function validateRedeem(
        NestVaultCoreTypes.NestVaultCoreStorage storage $,
        uint256 _shares,
        address _controller,
        address _receiver,
        address _caller
    ) external view {
        _validateCaller($, _controller, _caller);
        if (_receiver == address(0)) {
            revert Errors.ZeroAddress();
        }
        if (_shares == 0) {
            revert Errors.ZeroShares();
        }
        uint256 claimableShares = $.claimableRedeem[_controller].shares;
        if (claimableShares < _shares) {
            revert Errors.InsufficientClaimable();
        }
    }

    /// @notice Validates parameters for authorizeOperator operation
    function validateAuthorizeOperator(
        NestVaultCoreTypes.NestVaultCoreStorage storage $,
        address _controller,
        address _operator,
        bytes32 _nonce,
        uint256 _deadline
    ) external view {
        if (_controller == address(0)) revert Errors.ZeroAddress();
        if (_operator == address(0)) revert Errors.ZeroAddress();
        if (_controller == _operator) {
            revert Errors.ERC7540SelfOperatorNotAllowed();
        }
        if (block.timestamp > _deadline) {
            revert Errors.ERC7540Expired();
        }
        if ($.authorizations[_controller][_nonce]) {
            revert Errors.ERC7540UsedAuthorization();
        }
    }

    /// @notice Validates parameters for setOperator operation
    function validateSetOperator(
        NestVaultCoreTypes.NestVaultCoreStorage storage,
        /*$*/
        address _operator,
        address _caller
    ) external pure {
        if (_operator == address(0)) {
            revert Errors.ZeroAddress();
        }
        if (_caller == _operator) {
            revert Errors.ERC7540SelfOperatorNotAllowed();
        }
    }

    /// @notice Validates parameters for deposit operation
    function validateDeposit(
        NestVaultCoreTypes.NestVaultCoreStorage storage,
        /*$*/
        bool _isAuthorized,
        uint256 _assets,
        uint256 _shares
    ) external pure {
        if (!_isAuthorized) {
            revert Errors.Unauthorized();
        }
        if (_assets > 0 && _shares == 0) {
            revert Errors.ZeroShares();
        }
    }

    /// @notice Validates candidate accountant compatibility
    function validateSetAccountant(
        NestVaultCoreTypes.NestVaultCoreStorage storage,
        /*$*/
        address _accountant,
        ERC20 _asset
    ) external view {
        if (_accountant.code.length == 0) {
            revert Errors.IncompatibleAccountant();
        }
        (bool success, bytes memory returnData) =
            _accountant.staticcall(abi.encodeWithSelector(NestHubAccountant.getRateInQuoteSafe.selector, _asset));
        bool validResponse = success && returnData.length >= 32;
        bool revertedPaused = !success && returnData.length >= 4 && bytes4(returnData) == Errors.Paused.selector;

        if (!validResponse && !revertedPaused) {
            revert Errors.IncompatibleAccountant();
        }
    }

    /// @notice Validates fee configuration update for a given fee type
    function validateSetFee(
        NestVaultCoreTypes.NestVaultCoreStorage storage $,
        NestVaultCoreTypes.Fees _f,
        NestVaultCoreTypes.Fee calldata _fee
    ) external view {
        NestVaultCoreTypes.Fee storage maxFee = $.maxFees[_f];
        if (_fee.rate > maxFee.rate) revert Errors.InvalidFee();
        if (_fee.flat > maxFee.flat) revert Errors.InvalidFee();
    }

    /// @notice Validates max fee configuration update for a given fee type
    function validateSetMaxFee(
        NestVaultCoreTypes.NestVaultCoreStorage storage $,
        NestVaultCoreTypes.Fees _f,
        NestVaultCoreTypes.Fee calldata _maxFee
    ) external view {
        if (_maxFee.rate > NestVaultCoreTypes.FEE_CAP) revert Errors.InvalidFee();
        NestVaultCoreTypes.Fee storage currentFee = $.fees[_f];
        if (_maxFee.rate < currentFee.rate) revert Errors.InvalidFee();
        if (_maxFee.flat < currentFee.flat) revert Errors.InvalidFee();
    }

    /// @notice Validates fee claim request for a fee type
    function validateClaimFee(
        NestVaultCoreTypes.NestVaultCoreStorage storage $,
        NestVaultCoreTypes.Fees _f,
        address _receiver
    ) external view {
        if (_receiver == address(0)) {
            revert Errors.ZeroAddress();
        }
        if ($.claimableFees[_f] == 0) {
            revert Errors.ZeroFeesOwed();
        }
    }

    /// @notice Validates redeem payout is non-zero
    function validateRedeemPayout(
        NestVaultCoreTypes.NestVaultCoreStorage storage,
        /*$*/
        uint256 _assets,
        uint256 _shares,
        uint256 _claimableShares
    ) external pure {
        if (_assets == 0 && _shares != _claimableShares) {
            revert Errors.ERC7540ZeroPayout();
        }
    }

    /// @notice Validates operator registry compatibility
    function validateOperatorRegistry(
        NestVaultCoreTypes.NestVaultCoreStorage storage,
        /*$*/
        address _operatorRegistry
    )
        internal
        view
    {
        if (_operatorRegistry == address(0)) return;

        (bool success, bytes memory data) = _operatorRegistry.staticcall(
            abi.encodeWithSelector(IERC7540Operator.isOperator.selector, address(0), address(0))
        );
        if (!success || data.length < 32) {
            revert Errors.IncompatibleOperatorRegistry();
        }
    }

    /// @dev    Internal function to check if an operator is authorized for a given controller
    function isOperator(NestVaultCoreTypes.NestVaultCoreStorage storage $, address _controller, address _operator)
        internal
        view
        returns (bool)
    {
        bool _approved = $.isVaultOperator[_controller][_operator];
        OperatorRegistry registry = $.operatorRegistry;
        if (address(registry) == address(0)) return _approved;
        return _approved || registry.isOperator(_controller, _operator);
    }

    /// @notice Internal function to validate caller authorization
    function _validateCaller(NestVaultCoreTypes.NestVaultCoreStorage storage $, address _account, address _caller)
        private
        view
    {
        if (_account != _caller && !isOperator($, _account, _caller)) {
            revert Errors.Unauthorized();
        }
    }
}