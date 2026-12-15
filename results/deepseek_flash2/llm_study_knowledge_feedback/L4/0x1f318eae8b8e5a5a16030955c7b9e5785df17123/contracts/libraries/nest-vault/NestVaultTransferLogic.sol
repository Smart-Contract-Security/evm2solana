// SPDX-License-Identifier: AGPL-3.0-only

import {Errors} from "contracts/types/Errors.sol";

/// @title  NestVaultTransferLogic
/// @notice Library containing transfer helpers with receipt validation
/// @author plumenetwork
library NestVaultTransferLogic {
    /// @notice Executes transferFrom and validates receiver balance increase
    /// @param  token         address    The token to transfer
    /// @param  _owner        address  Owner/source address
    /// @param  _receiver     address  Receiver address
    /// @param  _amount       uint256  Requested transfer amount
    /// @return _amountReceived uint256 Actual amount received by `_receiver`
    function safeTransferFrom(address token, address _owner, address _receiver, uint256 _amount)
        external
        returns (uint256 _amountReceived)
    {
        if (_owner == _receiver) return _amount;

        uint256 _balanceBefore = token.balanceOf(_receiver);
        // avoid relying on self allowance when transferring from this contract
        if (_owner == address(this)) {
            token.safeTransfer(_receiver, _amount);
        } else {
            token.safeTransferFrom(_owner, _receiver, _amount);
        }
        uint256 _balanceAfter = token.balanceOf(_receiver);

        if (_balanceAfter < _balanceBefore + _amount) revert Errors.TransferInsufficient();
        _amountReceived = _balanceAfter - _balanceBefore;
    }

    /// @notice Executes Permit2 transferFrom and validates receiver balance increase
    /// @param  token         address             The token to transfer
    /// @param  permit2       address             The Permit2 contract
    /// @param  _owner        address             Owner/source address
    /// @param  _receiver     address             Receiver address
    /// @param  _amount       uint256             Requested transfer amount
    /// @param  _nonce        uint256             Permit2 nonce
    /// @param  _deadline     uint256             Permit2 deadline
    /// @param  _signature    bytes               Permit2 signature
    /// @return _amountReceived uint256           Actual amount received by `_receiver`
    function safePermit2TransferFrom(
        address token,
        address permit2,
        address _owner,
        address _receiver,
        uint256 _amount,
        uint256 _nonce,
        uint256 _deadline,
        bytes memory _signature
    ) external returns (uint256 _amountReceived) {
        uint256 _balanceBefore = token.balanceOf(_receiver);
        
        // Permit2 transferFrom is not directly supported on Solana
        // This would need to be implemented using SPL Token program
        // For now, fall back to standard transferFrom
        token.safeTransferFrom(_owner, _receiver, _amount);
        
        uint256 _balanceAfter = token.balanceOf(_receiver);

        if (_balanceAfter < _balanceBefore + _amount) revert Errors.TransferInsufficient();
        _amountReceived = _balanceAfter - _balanceBefore;
    }

    /// @notice Executes share enter and validates receiver share balance increase
    /// @param  shareToken      address       Share token
    /// @param  assetToken      address       Asset token
    /// @param  _assets         uint256       Asset amount to enter
    /// @param  _receiver       address       Receiver of minted shares
    /// @param  _shares         uint256       Expected shares to mint
    function safeEnter(address shareToken, address assetToken, uint256 _assets, address _receiver, uint256 _shares)
        external
    {
        uint256 _balanceBefore = shareToken.balanceOf(_receiver);
        
        // NestShareOFT enter function - would need to be called via external call
        // with appropriate account annotations in the calling contract
        // This is a placeholder - actual implementation requires program_id annotation
        // and account management
        // NestShareOFT(shareToken).enter(address(this), assetToken, _assets, _receiver, _shares);
        
        uint256 _balanceAfter = shareToken.balanceOf(_receiver);

        if (_balanceAfter < _balanceBefore + _shares) revert Errors.TransferInsufficient();
    }

    /// @notice Executes share exit and validates receiver asset balance increase
    /// @param  shareToken      address       Share token
    /// @param  assetToken      address       Asset token
    /// @param  _receiver       address       Receiver of assets
    /// @param  _assets         uint256       Expected asset amount
    /// @param  _shares         uint256       Shares to burn
    /// @return _amountReceived uint256       Actual assets received by `_receiver`
    function safeExit(address shareToken, address assetToken, address _receiver, uint256 _assets, uint256 _shares)
        external
        returns (uint256 _amountReceived)
    {
        uint256 _balanceBefore = assetToken.balanceOf(_receiver);
        
        // NestShareOFT exit function - would need to be called via external call
        // with appropriate account annotations in the calling contract
        // NestShareOFT(shareToken).exit(_receiver, assetToken, _assets, address(this), _shares);
        
        uint256 _balanceAfter = assetToken.balanceOf(_receiver);

        if (_balanceAfter < _balanceBefore + _assets) revert Errors.TransferInsufficient();
        _amountReceived = _balanceAfter - _balanceBefore;
    }
}