// SPDX-License-Identifier: AGPL-3.0-only
pragma solidity ^0.8.0;

interface IERC20 {
    function balanceOf(address account) external view returns (uint256);
    function transfer(address to, uint256 amount) external returns (bool);
    function transferFrom(address from, address to, uint256 amount) external returns (bool);
}

interface ISignatureTransfer {
    struct TokenPermissions {
        address token;
        uint256 amount;
    }
    struct PermitTransferFrom {
        TokenPermissions permitted;
        uint256 nonce;
        uint256 deadline;
    }
    struct SignatureTransferDetails {
        address to;
        uint256 requestedAmount;
    }
    function permitTransferFrom(
        PermitTransferFrom calldata permit,
        SignatureTransferDetails calldata transferDetails,
        address owner,
        bytes calldata signature
    ) external;
}

interface INestShareOFT {
    function balanceOf(address account) external view returns (uint256);
    function enter(address caller, address assetToken, uint256 assets, address receiver, uint256 shares) external;
    function exit(address receiver, address assetToken, uint256 assets, address caller, uint256 shares) external;
}

error TransferInsufficient();

library NestVaultTransferLogic {

    function safeTransferFrom(IERC20 token, address _owner, address _receiver, uint256 _amount)
        internal
        returns (uint256 _amountReceived)
    {
        if (_owner == _receiver) return _amount;

        uint256 _balanceBefore = token.balanceOf(_receiver);
        token.transferFrom(_owner, _receiver, _amount);
        uint256 _balanceAfter = token.balanceOf(_receiver);

        if (_balanceAfter < _balanceBefore + _amount) revert TransferInsufficient();
        _amountReceived = _balanceAfter - _balanceBefore;
    }

    function safePermit2TransferFrom(
        IERC20 token,
        ISignatureTransfer permit2,
        address _owner,
        address _receiver,
        uint256 _amount,
        uint256 _nonce,
        uint256 _deadline,
        bytes memory _signature
    ) internal returns (uint256 _amountReceived) {
        uint256 _balanceBefore = token.balanceOf(_receiver);
        permit2.permitTransferFrom(
            ISignatureTransfer.PermitTransferFrom({
                permitted: ISignatureTransfer.TokenPermissions({token: address(token), amount: _amount}),
                nonce: _nonce,
                deadline: _deadline
            }),
            ISignatureTransfer.SignatureTransferDetails({to: _receiver, requestedAmount: _amount}),
            _owner,
            _signature
        );
        uint256 _balanceAfter = token.balanceOf(_receiver);

        if (_balanceAfter < _balanceBefore + _amount) revert TransferInsufficient();
        _amountReceived = _balanceAfter - _balanceBefore;
    }

    function safeEnter(INestShareOFT shareToken, IERC20 assetToken, uint256 _assets, address _receiver, uint256 _shares)
        internal
    {
        uint256 _balanceBefore = shareToken.balanceOf(_receiver);
        shareToken.enter(address(this), address(assetToken), _assets, _receiver, _shares);
        uint256 _balanceAfter = shareToken.balanceOf(_receiver);

        if (_balanceAfter < _balanceBefore + _shares) revert TransferInsufficient();
    }

    function safeExit(INestShareOFT shareToken, IERC20 assetToken, address _receiver, uint256 _assets, uint256 _shares)
        internal
        returns (uint256 _amountReceived)
    {
        uint256 _balanceBefore = assetToken.balanceOf(_receiver);
        shareToken.exit(_receiver, address(assetToken), _assets, address(this), _shares);
        uint256 _balanceAfter = assetToken.balanceOf(_receiver);

        if (_balanceAfter < _balanceBefore + _assets) revert TransferInsufficient();
        _amountReceived = _balanceAfter - _balanceBefore;
    }
}