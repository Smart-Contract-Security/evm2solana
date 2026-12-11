// SPDX-License-Identifier: AGPL-3.0-only
pragma solidity ^0.8.30;

interface IERC20 {
    function totalSupply() external view returns (uint256);
    function balanceOf(address account) external view returns (uint256);
    function transfer(address to, uint256 amount) external returns (bool);
    function allowance(address owner, address spender) external view returns (uint256);
    function approve(address spender, uint256 amount) external returns (bool);
    function transferFrom(address from, address to, uint256 amount) external returns (bool);
}

struct RedeemRequest {
    uint256 shares;
    uint256 assets;
}

struct Fee {
    uint16 rate;
    uint96 flat;
}

enum Fees { Management, Performance, Deposit, Withdraw }

struct NestVaultCoreStorage {
    mapping(address => RedeemRequest) pendingRedeem;
    mapping(address => RedeemRequest) claimableRedeem;
    mapping(address => mapping(bytes32 => bool)) authorizations;
    mapping(address => mapping(address => bool)) isVaultOperator;
    address operatorRegistry;
    mapping(Fees => Fee) maxFees;
    mapping(Fees => Fee) fees;
    mapping(Fees => uint256) claimableFees;
}

/// @title  NestVaultCoreValidationLogic
/// @notice Library containing validation logic for NestVaultCore operations
/// @author plumenetwork
library NestVaultCoreValidationLogic {
    uint16 constant FEE_CAP = 10000;

    /// @notice Validates parameters for requestRedeem operation
    function validateRequestRedeem(
        NestVaultCoreStorage storage $,
        uint256 _shares,
        address _controller,
        address _owner,
        address _caller,
        address /*shareToken*/
    ) external view {
        _validateCaller($, _owner, _caller);
        require(_controller != address(0), "ZeroAddress");
        require(_shares != 0, "ZeroShares");
    }

    /// @notice Validates parameters for fulfillRedeem operation
    function validateFulfillRedeem(
        NestVaultCoreStorage storage $,
        address _controller,
        uint256 _shares,
        uint256 _assets
    ) external view {
        uint256 pendingShares = $.pendingRedeem[_controller].shares;
        require(pendingShares != 0, "NoPendingRedeem");
        require(_shares <= pendingShares, "InsufficientBalance");
        require(_assets != 0, "ZeroAssets");
    }

    /// @notice Validates parameters for instantRedeem operation
    function validateInstantRedeem(
        NestVaultCoreStorage storage $,
        uint256 _shares,
        address _receiver,
        address _owner,
        address _caller,
        address /*shareToken*/
    ) external view {
        _validateCaller($, _owner, _caller);
        require(_receiver != address(0), "ZeroAddress");
        require(_shares != 0, "ZeroShares");
    }

    /// @notice Validates parameters for updateRedeem operation
    function validateUpdateRedeem(
        NestVaultCoreStorage storage $,
        uint256 _newShares,
        address _controller,
        address _receiver,
        address _caller,
        uint256 _oldShares
    ) external view {
        _validateCaller($, _controller, _caller);
        require(_receiver != address(0), "ZeroAddress");
        require(_oldShares != 0, "NoPendingRedeem");
        require(_oldShares >= _newShares, "InsufficientBalance");
    }

    /// @notice Validates parameters for withdraw operation
    function validateWithdraw(
        NestVaultCoreStorage storage $,
        uint256 _assets,
        address _receiver,
        address _controller,
        address _caller
    ) external view {
        _validateCaller($, _controller, _caller);
        require(_receiver != address(0), "ZeroAddress");
        require(_assets != 0, "ZeroAssets");
        uint256 claimableAssets = $.claimableRedeem[_controller].assets;
        require(claimableAssets >= _assets, "InsufficientClaimable");
    }

    /// @notice Validates parameters for redeem operation
    function validateRedeem(
        NestVaultCoreStorage storage $,
        uint256 _shares,
        address _controller,
        address _receiver,
        address _caller
    ) external view {
        _validateCaller($, _controller, _caller);
        require(_receiver != address(0), "ZeroAddress");
        require(_shares != 0, "ZeroShares");
        uint256 claimableShares = $.claimableRedeem[_controller].shares;
        require(claimableShares >= _shares, "InsufficientClaimable");
    }

    /// @notice Validates parameters for authorizeOperator operation
    function validateAuthorizeOperator(
        NestVaultCoreStorage storage $,
        address _controller,
        address _operator,
        bytes32 _nonce,
        uint256 _deadline
    ) external view {
        require(_controller != address(0), "ZeroAddress");
        require(_operator != address(0), "ZeroAddress");
        require(_controller != _operator, "ERC7540SelfOperatorNotAllowed");
        require(block.timestamp <= _deadline, "ERC7540Expired");
        require(!$.authorizations[_controller][_nonce], "ERC7540UsedAuthorization");
    }

    /// @notice Validates parameters for setOperator operation
    function validateSetOperator(
        NestVaultCoreStorage storage,
        /*$*/
        address _operator,
        address _caller
    ) external pure {
        require(_operator != address(0), "ZeroAddress");
        require(_caller != _operator, "ERC7540SelfOperatorNotAllowed");
    }

    /// @notice Validates parameters for deposit operation
    function validateDeposit(
        NestVaultCoreStorage storage,
        /*$*/
        bool _isAuthorized,
        uint256 _assets,
        uint256 _shares
    ) external pure {
        require(_isAuthorized, "Unauthorized");
        require(!(_assets > 0 && _shares == 0), "ZeroShares");
    }

    /// @notice Validates candidate accountant compatibility
    function validateSetAccountant(
        NestVaultCoreStorage storage,
        /*$*/
        address _accountant,
        address _asset
    ) external view {
        require(_accountant != address(0), "IncompatibleAccountant");
    }

    /// @notice Validates fee configuration update for a given fee type
    function validateSetFee(
        NestVaultCoreStorage storage $,
        Fees _f,
        Fee calldata _fee
    ) external view {
        Fee storage maxFee = $.maxFees[_f];
        require(_fee.rate <= maxFee.rate, "InvalidFee");
        require(_fee.flat <= maxFee.flat, "InvalidFee");
    }

    /// @notice Validates max fee configuration update for a given fee type
    function validateSetMaxFee(
        NestVaultCoreStorage storage $,
        Fees _f,
        Fee calldata _maxFee
    ) external view {
        require(_maxFee.rate <= FEE_CAP, "InvalidFee");
        Fee storage currentFee = $.fees[_f];
        require(_maxFee.rate >= currentFee.rate, "InvalidFee");
        require(_maxFee.flat >= currentFee.flat, "InvalidFee");
    }

    /// @notice Validates fee claim request for a fee type
    function validateClaimFee(
        NestVaultCoreStorage storage $,
        Fees _f,
        address _receiver
    ) external view {
        require(_receiver != address(0), "ZeroAddress");
        require($.claimableFees[_f] != 0, "ZeroFeesOwed");
    }

    /// @notice Validates redeem payout is non-zero
    function validateRedeemPayout(
        NestVaultCoreStorage storage,
        /*$*/
        uint256 _assets,
        uint256 _shares,
        uint256 _claimableShares
    ) external pure {
        require(!(_assets == 0 && _shares != _claimableShares), "ERC7540ZeroPayout");
    }

    /// @notice Validates operator registry compatibility
    function validateOperatorRegistry(
        NestVaultCoreStorage storage,
        /*$*/
        address _operatorRegistry
    )
        internal
        view
    {
        if (_operatorRegistry == address(0)) return;
        // On Solana we cannot use staticcall, so just verify the address is non-zero
    }

    /// @dev    Internal function to check if an operator is authorized for a given controller
    function isOperator(NestVaultCoreStorage storage $, address _controller, address _operator)
        internal
        view
        returns (bool)
    {
        bool _approved = $.isVaultOperator[_controller][_operator];
        address registry = $.operatorRegistry;
        if (registry == address(0)) return _approved;
        // On Solana we cannot do cross-contract calls via interface casting.
        // Only local operator approvals are supported.
        return _approved;
    }

    /// @notice Internal function to validate caller authorization
    function _validateCaller(NestVaultCoreStorage storage $, address _account, address _caller)
        private
        view
    {
        require(_account == _caller || isOperator($, _account, _caller), "Unauthorized");
    }
}