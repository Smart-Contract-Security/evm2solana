contract NestVaultCoreValidationLogic {
    struct Fee {
        uint64 rate;
        uint64 flat;
    }

    struct RedeemRequest {
        uint64 shares;
        uint64 assets;
    }

    struct NestVaultCoreStorage {
        mapping(address => RedeemRequest) pendingRedeem;
        mapping(address => RedeemRequest) claimableRedeem;
        mapping(address => mapping(bytes32 => bool)) authorizations;
        mapping(uint8 => Fee) maxFees;
        mapping(uint8 => Fee) fees;
        mapping(uint8 => uint64) claimableFees;
        mapping(address => mapping(address => bool)) isVaultOperator;
        address operatorRegistry;
    }

    uint64 constant FEE_CAP = 10000;

    function validateRequestRedeem(
        NestVaultCoreStorage storage $,
        uint64 _shares,
        address _controller,
        address _owner,
        address _caller
    ) public view {
        _validateCaller($, _owner, _caller);
        if (_controller == address(0)) {
            revert();
        }
        if (_shares == 0) {
            revert();
        }
    }

    function validateFulfillRedeem(
        NestVaultCoreStorage storage $,
        address _controller,
        uint64 _shares,
        uint64 _assets
    ) public view {
        uint64 pendingShares = $.pendingRedeem[_controller].shares;
        if (pendingShares == 0) {
            revert();
        }
        if (_shares > pendingShares) {
            revert();
        }
        if (_assets == 0) {
            revert();
        }
    }

    function validateInstantRedeem(
        NestVaultCoreStorage storage $,
        uint64 _shares,
        address _receiver,
        address _owner,
        address _caller
    ) public view {
        _validateCaller($, _owner, _caller);
        if (_receiver == address(0)) {
            revert();
        }
        if (_shares == 0) {
            revert();
        }
    }

    function validateUpdateRedeem(
        NestVaultCoreStorage storage $,
        uint64 _newShares,
        address _controller,
        address _receiver,
        address _caller,
        uint64 _oldShares
    ) public view {
        _validateCaller($, _controller, _caller);
        if (_receiver == address(0)) {
            revert();
        }
        if (_oldShares == 0) {
            revert();
        }
        if (_oldShares < _newShares) {
            revert();
        }
    }

    function validateWithdraw(
        NestVaultCoreStorage storage $,
        uint64 _assets,
        address _receiver,
        address _controller,
        address _caller
    ) public view {
        _validateCaller($, _controller, _caller);
        if (_receiver == address(0)) {
            revert();
        }
        if (_assets == 0) {
            revert();
        }
        uint64 claimableAssets = $.claimableRedeem[_controller].assets;
        if (claimableAssets < _assets) {
            revert();
        }
    }

    function validateRedeem(
        NestVaultCoreStorage storage $,
        uint64 _shares,
        address _controller,
        address _receiver,
        address _caller
    ) public view {
        _validateCaller($, _controller, _caller);
        if (_receiver == address(0)) {
            revert();
        }
        if (_shares == 0) {
            revert();
        }
        uint64 claimableShares = $.claimableRedeem[_controller].shares;
        if (claimableShares < _shares) {
            revert();
        }
    }

    function validateAuthorizeOperator(
        NestVaultCoreStorage storage $,
        address _controller,
        address _operator,
        bytes32 _nonce,
        uint64 _deadline
    ) public view {
        if (_controller == address(0)) revert();
        if (_operator == address(0)) revert();
        if (_controller == _operator) {
            revert();
        }
        if (block.timestamp > _deadline) {
            revert();
        }
        if ($.authorizations[_controller][_nonce]) {
            revert();
        }
    }

    function validateSetOperator(
        NestVaultCoreStorage storage,
        address _operator,
        address _caller
    ) public pure {
        if (_operator == address(0)) {
            revert();
        }
        if (_caller == _operator) {
            revert();
        }
    }

    function validateDeposit(
        NestVaultCoreStorage storage,
        bool _isAuthorized,
        uint64 _assets,
        uint64 _shares
    ) public pure {
        if (!_isAuthorized) {
            revert();
        }
        if (_assets > 0 && _shares == 0) {
            revert();
        }
    }

    function validateSetAccountant(
        NestVaultCoreStorage storage,
        address _accountant
    ) public view {
        if (_accountant == address(0)) {
            revert();
        }
    }

    function validateSetFee(
        NestVaultCoreStorage storage $,
        uint8 _f,
        Fee calldata _fee
    ) public view {
        Fee storage maxFee = $.maxFees[_f];
        if (_fee.rate > maxFee.rate) revert();
        if (_fee.flat > maxFee.flat) revert();
    }

    function validateSetMaxFee(
        NestVaultCoreStorage storage $,
        uint8 _f,
        Fee calldata _maxFee
    ) public view {
        if (_maxFee.rate > FEE_CAP) revert();
        Fee storage currentFee = $.fees[_f];
        if (_maxFee.rate < currentFee.rate) revert();
        if (_maxFee.flat < currentFee.flat) revert();
    }

    function validateClaimFee(
        NestVaultCoreStorage storage $,
        uint8 _f,
        address _receiver
    ) public view {
        if (_receiver == address(0)) {
            revert();
        }
        if ($.claimableFees[_f] == 0) {
            revert();
        }
    }

    function validateRedeemPayout(
        NestVaultCoreStorage storage,
        uint64 _assets,
        uint64 _shares,
        uint64 _claimableShares
    ) public pure {
        if (_assets == 0 && _shares != _claimableShares) {
            revert();
        }
    }

    function validateOperatorRegistry(
        NestVaultCoreStorage storage,
        address _operatorRegistry
    ) internal view {
        if (_operatorRegistry == address(0)) return;
    }

    function isOperator(NestVaultCoreStorage storage $, address _controller, address _operator)
        internal
        view
        returns (bool)
    {
        bool _approved = $.isVaultOperator[_controller][_operator];
        address registry = $.operatorRegistry;
        if (registry == address(0)) return _approved;
        return _approved;
    }

    function _validateCaller(NestVaultCoreStorage storage $, address _account, address _caller)
        private
        view
    {
        if (_account != _caller && !isOperator($, _account, _caller)) {
            revert();
        }
    }
}