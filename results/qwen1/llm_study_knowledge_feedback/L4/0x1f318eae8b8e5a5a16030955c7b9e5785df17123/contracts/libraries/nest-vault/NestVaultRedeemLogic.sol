contract NestVaultRedeemLogic {

    event RedeemFulfilled(address controller, uint64 shares, uint64 assets, uint64 actualAssets);
    event RedeemUpdated(address controller, address receiver, address caller, uint64 oldShares, uint64 newShares);
    event InstantRedeem(uint64 shares, uint64 assets, uint64 postFeeAmount, address receiver);
    event Withdraw(address caller, address receiver, address controller, uint64 assets, uint64 shares);
    event RedeemRequest(address controller, address owner, uint64 requestId, address sender, uint64 shares);
    event FeeAccrued(uint8 feeType, address controller, uint64 amount);

    struct Fee {
        uint64 rate;
        uint64 flat;
    }

    struct PendingRedeem {
        uint64 shares;
    }

    struct ClaimableRedeem {
        uint64 assets;
        uint64 shares;
    }

    struct NestVaultCoreStorage {
        mapping(address => PendingRedeem) pendingRedeem;
        mapping(address => ClaimableRedeem) claimableRedeem;
        mapping(uint8 => Fee) fees;
        mapping(uint8 => uint64) claimableFees;
        uint64 totalPendingShares;
        address accountant;
    }

    uint8 constant REDEMPTION = 0;
    uint8 constant INSTANT_REDEMPTION = 1;
    uint64 constant FEE_DENOMINATOR = 10000;
    uint64 constant FEE_CAP = 5000;

    function mulDivDown(uint64 x, uint64 y, uint64 d) internal pure returns (uint64) {
        return uint64((uint128(x) * uint128(y)) / uint128(d));
    }

    function convertToAssets(uint64 _shares, uint64 _rate) internal pure returns (uint64) {
        return mulDivDown(_shares, _rate, 1e18);
    }

    function calculatePostFeeAmounts(uint64 _amount, uint64 _rate, uint64 _flat) internal pure returns (uint64 netReceived, uint64 feeAmount) {
        uint64 pctFee = mulDivDown(_amount, _rate, FEE_DENOMINATOR);
        feeAmount = pctFee + _flat;
        if (feeAmount > _amount) {
            feeAmount = _amount;
        }
        netReceived = _amount - feeAmount;
    }

    function validateRequestRedeem(NestVaultCoreStorage storage $, uint64 _shares, address _controller, address _owner, address _caller, address shareToken) internal view {}
    function validateFulfillRedeem(NestVaultCoreStorage storage $, address _controller, uint64 _shares, uint64 _grossAssets) internal view {}
    function validateInstantRedeem(NestVaultCoreStorage storage $, uint64 _shares, address _receiver, address _owner, address _caller, address shareToken) internal view {}
    function validateUpdateRedeem(NestVaultCoreStorage storage $, uint64 _newShares, address _controller, address _receiver, address _caller, uint64 _oldShares) internal view {}
    function validateWithdraw(NestVaultCoreStorage storage $, uint64 _assets, address _receiver, address _controller, address _caller) internal view {}
    function validateRedeem(NestVaultCoreStorage storage $, uint64 _shares, address _controller, address _receiver, address _caller) internal view {}

    function safeExit(address shareToken, address assetToken, address to, uint64 _assets, uint64 _shares) internal returns (uint64) {
        return _assets;
    }

    function safeTransferFrom(address token, address from, address to, uint64 amount) internal returns (uint64) {
        return amount;
    }

    function increaseTotalPendingShares(address accountant, uint64 _amount) external {}
    function decreaseTotalPendingShares(address accountant, uint64 _amount) external {}

    @account(dataAccount)
    @mutableSigner(caller)
    function executeRequestRedeem(
        NestVaultCoreStorage storage $,
        uint64 _shares,
        address _controller,
        address _owner,
        address _caller,
        address shareToken
    ) external returns (uint64 requestId) {
        validateRequestRedeem($, _shares, _controller, _owner, _caller, shareToken);

        uint64 _currentPendingShares = $.pendingRedeem[_controller].shares;
        $.pendingRedeem[_controller].shares = _shares + _currentPendingShares;
        $.totalPendingShares = $.totalPendingShares + _shares;
        _tryUpdateTotalPendingShares($.accountant, true, _shares);

        emit RedeemRequest(_controller, _owner, 0, _caller, _shares);

        return 0;
    }

    @account(dataAccount)
    function executeFulfillRedeem(
        NestVaultCoreStorage storage $,
        address _controller,
        uint64 _shares,
        address shareToken,
        address assetToken,
        uint64 _rate
    ) external returns (uint64 _assets) {
        uint64 _grossAssets = convertToAssets(_shares, _rate);

        validateFulfillRedeem($, _controller, _shares, _grossAssets);

        uint64 _amountReceived = safeExit(shareToken, assetToken, tx.accounts.dataAccount.key, _grossAssets, _shares);

        Fee storage _feeConfig = $.fees[REDEMPTION];
        (uint64 _netReceived, uint64 _feeAmount) = calculatePostFeeAmounts(_amountReceived, _feeConfig.rate, _feeConfig.flat);
        require(_netReceived > 0);
        if (
            _feeConfig.flat > 0
                && mulDivDown(_feeConfig.flat, FEE_DENOMINATOR, _amountReceived) > FEE_CAP
        ) {
            revert();
        }
        if (_feeAmount > 0) {
            $.claimableFees[REDEMPTION] += _feeAmount;
            emit FeeAccrued(REDEMPTION, _controller, _feeAmount);
        }

        $.pendingRedeem[_controller].shares -= _shares;
        $.totalPendingShares = $.totalPendingShares - _shares;
        $.claimableRedeem[_controller].assets += _netReceived;
        $.claimableRedeem[_controller].shares += _shares;
        _tryUpdateTotalPendingShares($.accountant, false, _shares);

        emit RedeemFulfilled(_controller, _shares, _grossAssets, _netReceived);

        _assets = _netReceived;
    }

    @account(dataAccount)
    function executeInstantRedeem(
        NestVaultCoreStorage storage $,
        uint64 _shares,
        address _receiver,
        address _owner,
        address _caller,
        address shareToken,
        address assetToken,
        uint64 _rate
    ) external returns (uint64 _postFeeAmount, uint64 _feeAmount) {
        validateInstantRedeem($, _shares, _receiver, _owner, _caller, shareToken);

        uint64 _assets = convertToAssets(_shares, _rate);
        Fee storage _feeConfig = $.fees[INSTANT_REDEMPTION];
        (uint64 expectedPostFeeAmount,) = calculatePostFeeAmounts(_assets, _feeConfig.rate, _feeConfig.flat);

        require(expectedPostFeeAmount > 0);
        uint64 amountReceived = safeExit(shareToken, assetToken, tx.accounts.dataAccount.key, _assets, _shares);

        _postFeeAmount = safeTransferFrom(assetToken, tx.accounts.dataAccount.key, _receiver, expectedPostFeeAmount);

        _feeAmount = amountReceived - _postFeeAmount;

        if (_feeAmount > 0) {
            safeTransferFrom(assetToken, tx.accounts.dataAccount.key, shareToken, _feeAmount);
            emit FeeAccrued(INSTANT_REDEMPTION, _owner, _feeAmount);
        }

        emit InstantRedeem(_shares, _assets, _postFeeAmount, _receiver);

        return (_postFeeAmount, _feeAmount);
    }

    @account(dataAccount)
    function executeUpdateRedeem(
        NestVaultCoreStorage storage $,
        uint64 _newShares,
        address _controller,
        address _receiver,
        address _caller,
        address shareToken
    ) external {
        uint64 _oldShares = $.pendingRedeem[_controller].shares;

        validateUpdateRedeem($, _newShares, _controller, _receiver, _caller, _oldShares);

        if (_newShares == _oldShares) {
            return;
        }

        uint64 _returnAmount = _oldShares - _newShares;
        $.totalPendingShares = $.totalPendingShares - _returnAmount;
        $.pendingRedeem[_controller].shares = _newShares;
        _tryUpdateTotalPendingShares($.accountant, false, _returnAmount);

        safeTransferFrom(shareToken, tx.accounts.dataAccount.key, _receiver, _returnAmount);

        emit RedeemUpdated(_controller, _receiver, _caller, _oldShares, _newShares);
    }

    @account(dataAccount)
    function executeWithdraw(
        NestVaultCoreStorage storage $,
        uint64 _assets,
        address _receiver,
        address _controller,
        address _caller,
        address assetToken
    ) external returns (uint64 _shares) {
        validateWithdraw($, _assets, _receiver, _controller, _caller);

        ClaimableRedeem storage claimableRedeem = $.claimableRedeem[_controller];
        _shares = mulDivDown(_assets, $.claimableRedeem[_controller].shares, $.claimableRedeem[_controller].assets);

        if (_assets == claimableRedeem.assets) {
            claimableRedeem.assets = 0;
            claimableRedeem.shares = 0;
        } else {
            require(_shares > 0);
            claimableRedeem.assets -= _assets;
            claimableRedeem.shares -= _shares;
        }

        safeTransferFrom(assetToken, tx.accounts.dataAccount.key, _receiver, _assets);

        emit Withdraw(_caller, _receiver, _controller, _assets, _shares);
    }

    @account(dataAccount)
    function executeRedeem(
        NestVaultCoreStorage storage $,
        uint64 _shares,
        address _receiver,
        address _controller,
        address _caller,
        address assetToken
    ) external returns (uint64 _assets) {
        validateRedeem($, _shares, _controller, _receiver, _caller);

        ClaimableRedeem storage claimableRedeem = $.claimableRedeem[_controller];

        if (_shares == claimableRedeem.shares) {
            _assets = claimableRedeem.assets;
            claimableRedeem.assets = 0;
            claimableRedeem.shares = 0;
        } else {
            _assets = mulDivDown(_shares, claimableRedeem.assets, claimableRedeem.shares);
            require(_assets > 0);
            claimableRedeem.assets -= _assets;
            claimableRedeem.shares -= _shares;
        }

        safeTransferFrom(assetToken, tx.accounts.dataAccount.key, _receiver, _assets);

        emit Withdraw(_caller, _receiver, _controller, _assets, _shares);
    }

    function _tryUpdateTotalPendingShares(address accountant, bool isIncrease, uint64 _amount) internal {
        if (accountant == address(0)) return;
        if (isIncrease) {
            NestHubAccountant(accountant).increaseTotalPendingShares{accounts: [AccountMeta({pubkey: accountant, is_signer: false, is_writable: true})]}(_amount);
        } else {
            NestHubAccountant(accountant).decreaseTotalPendingShares{accounts: [AccountMeta({pubkey: accountant, is_signer: false, is_writable: true})]}(_amount);
        }
    }
}

@program_id("NestHubAccountant11111111111111111111111111111111")
contract NestHubAccountant {
    @account(accountant)
    function increaseTotalPendingShares(uint64 _amount) external {}

    @account(accountant)
    function decreaseTotalPendingShares(uint64 _amount) external {}
}