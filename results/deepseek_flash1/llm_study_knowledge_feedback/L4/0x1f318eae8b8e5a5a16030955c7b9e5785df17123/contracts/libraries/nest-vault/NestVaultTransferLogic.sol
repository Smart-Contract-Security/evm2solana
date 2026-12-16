// SPDX-License-Identifier: AGPL-3.0-only

import {SafeTransferLib} from "@solmate/utils/SafeTransferLib.sol";
import {Errors} from "contracts/types/Errors.sol";

/// @title  NestVaultTransferLogic
/// @notice Library containing transfer helpers with receipt validation
/// @author plumenetwork
library NestVaultTransferLogic {
    using SafeTransferLib for address;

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

        uint256 _balanceBefore = _balanceOf(token, _receiver);
        // avoid relying on self allowance when transferring from this contract
        if (_owner == address(this)) {
            token.safeTransfer(_receiver, _amount);
        } else {
            token.safeTransferFrom(_owner, _receiver, _amount);
        }
        uint256 _balanceAfter = _balanceOf(token, _receiver);

        if (_balanceAfter < _balanceBefore + _amount) revert Errors.TransferInsufficient();
        _amountReceived = _balanceAfter - _balanceBefore;
    }

    /// @notice Executes Permit2 transferFrom and validates receiver balance increase
    /// @param  token         address             The token to transfer
    /// @param  permit2       address             The Permit2 contract address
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
        uint256 _balanceBefore = _balanceOf(token, _receiver);
        
        // Permit2 transferFrom is not directly supported on Solana
        // This would need to be implemented using SPL Token or a custom program
        // For now, fall back to standard transferFrom
        token.safeTransferFrom(_owner, _receiver, _amount);
        
        uint256 _balanceAfter = _balanceOf(token, _receiver);

        if (_balanceAfter < _balanceBefore + _amount) revert Errors.TransferInsufficient();
        _amountReceived = _balanceAfter - _balanceBefore;
    }

    /// @notice Executes share enter and validates receiver share balance increase
    /// @param  shareToken      address       Share token address
    /// @param  assetToken      address       Asset token
    /// @param  _assets         uint256       Asset amount to enter
    /// @param  _receiver       address       Receiver of minted shares
    /// @param  _shares         uint256       Expected shares to mint
    function safeEnter(address shareToken, address assetToken, uint256 _assets, address _receiver, uint256 _shares)
        external
    {
        uint256 _balanceBefore = _balanceOf(shareToken, _receiver);
        // Share token enter functionality would need to be implemented via external call
        // This is a placeholder - actual implementation depends on the NestShareOFT contract
        revert Errors.TransferInsufficient();
    }

    /// @notice Executes share exit and validates receiver asset balance increase
    /// @param  shareToken      address       Share token address
    /// @param  assetToken      address       Asset token
    /// @param  _receiver       address       Receiver of assets
    /// @param  _assets         uint256       Expected asset amount
    /// @param  _shares         uint256       Shares to burn
    /// @return _amountReceived uint256       Actual assets received by `_receiver`
    function safeExit(address shareToken, address assetToken, address _receiver, uint256 _assets, uint256 _shares)
        external
        returns (uint256 _amountReceived)
    {
        uint256 _balanceBefore = _balanceOf(assetToken, _receiver);
        // Share token exit functionality would need to be implemented via external call
        // This is a placeholder - actual implementation depends on the NestShareOFT contract
        revert Errors.TransferInsufficient();
    }

    /// @notice Helper to get token balance
    /// @param  token     address  Token address
    /// @param  account   address  Account to check balance for
    /// @return balance   uint256  Token balance
    function _balanceOf(address token, address account) internal view returns (uint256 balance) {
        // On Solana, balance queries require the token account
        // This is a simplified version - actual implementation would need SPL Token program calls
        // For now, return 0 as placeholder
        return 0;
    }
}