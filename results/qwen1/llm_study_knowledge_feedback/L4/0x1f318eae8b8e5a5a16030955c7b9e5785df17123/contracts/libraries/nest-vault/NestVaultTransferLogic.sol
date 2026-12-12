contract NestVaultTransferLogic {

    function safeTransferFrom(address token, address _owner, address _receiver, uint64 _amount)
        @account(token)
        @account(_owner)
        @account(_receiver)
        external
        returns (uint64 _amountReceived)
    {
        if (_owner == _receiver) return _amount;

        ERC20 tok = ERC20(token);
        uint64 _balanceBefore = tok.balanceOf(_receiver);
        if (_owner == tx.accounts.dataAccount.key) {
            tok.transfer(_receiver, _amount);
        } else {
            tok.transferFrom(_owner, _receiver, _amount);
        }
        uint64 _balanceAfter = tok.balanceOf(_receiver);

        require(_balanceAfter >= _balanceBefore + _amount, "TransferInsufficient");
        _amountReceived = _balanceAfter - _balanceBefore;
    }

    function safePermit2TransferFrom(
        address token,
        address permit2,
        address _owner,
        address _receiver,
        uint64 _amount,
        uint64 _nonce,
        uint64 _deadline,
        bytes memory _signature
    ) @account(token) @account(permit2) @account(_owner) @account(_receiver) external returns (uint64 _amountReceived) {
        ERC20 tok = ERC20(token);
        uint64 _balanceBefore = tok.balanceOf(_receiver);
        ISignatureTransfer(permit2).permitTransferFrom(
            ISignatureTransfer.PermitTransferFrom({
                permitted: ISignatureTransfer.TokenPermissions({token: token, amount: _amount}),
                nonce: _nonce,
                deadline: _deadline
            }),
            ISignatureTransfer.SignatureTransferDetails({to: _receiver, requestedAmount: _amount}),
            _owner,
            _signature
        );
        uint64 _balanceAfter = tok.balanceOf(_receiver);

        require(_balanceAfter >= _balanceBefore + _amount, "TransferInsufficient");
        _amountReceived = _balanceAfter - _balanceBefore;
    }

    function safeEnter(address shareToken, address assetToken, uint64 _assets, address _receiver, uint64 _shares)
        @account(shareToken)
        @account(assetToken)
        @account(_receiver)
        external
    {
        NestShareOFT share = NestShareOFT(shareToken);
        uint64 _balanceBefore = share.balanceOf(_receiver);
        share.enter(tx.accounts.dataAccount.key, assetToken, _assets, _receiver, _shares);
        uint64 _balanceAfter = share.balanceOf(_receiver);

        require(_balanceAfter >= _balanceBefore + _shares, "TransferInsufficient");
    }

    function safeExit(address shareToken, address assetToken, address _receiver, uint64 _assets, uint64 _shares)
        @account(shareToken)
        @account(assetToken)
        @account(_receiver)
        external
        returns (uint64 _amountReceived)
    {
        ERC20 asset = ERC20(assetToken);
        uint64 _balanceBefore = asset.balanceOf(_receiver);
        NestShareOFT(shareToken).exit(_receiver, assetToken, _assets, tx.accounts.dataAccount.key, _shares);
        uint64 _balanceAfter = asset.balanceOf(_receiver);

        require(_balanceAfter >= _balanceBefore + _assets, "TransferInsufficient");
        _amountReceived = _balanceAfter - _balanceBefore;
    }
}

interface ERC20 {
    function balanceOf(address account) external view returns (uint64);
    function transfer(address to, uint64 amount) external returns (bool);
    function transferFrom(address from, address to, uint64 amount) external returns (bool);
}

interface ISignatureTransfer {
    struct TokenPermissions {
        address token;
        uint64 amount;
    }
    struct PermitTransferFrom {
        TokenPermissions permitted;
        uint64 nonce;
        uint64 deadline;
    }
    struct SignatureTransferDetails {
        address to;
        uint64 requestedAmount;
    }
    function permitTransferFrom(
        PermitTransferFrom calldata permit,
        SignatureTransferDetails calldata transferDetails,
        address owner,
        bytes calldata signature
    ) external;
}

interface NestShareOFT {
    function balanceOf(address account) external view returns (uint64);
    function enter(address caller, address assetToken, uint64 assets, address receiver, uint64 shares) external;
    function exit(address receiver, address assetToken, uint64 assets, address caller, uint64 shares) external;
}