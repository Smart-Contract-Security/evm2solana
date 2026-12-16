// SPDX-License-Identifier: AGPL-3.0-only
pragma solidity ^0.8.30;

import {SafeTransferLib} from "@solmate/utils/SafeTransferLib.sol";
import {Errors} from "contracts/types/Errors.sol";

/// @title  NestVaultTransferLogic
/// @notice Library containing transfer helpers with receipt validation
/// @author plumenetwork
/// @custom:oz-upgrades-unsafe-allow external-library-linking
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
            _safeTransfer(token, _receiver, _amount);
        } else {
            _safeTransferFrom(token, _owner, _receiver, _amount);
        }
        uint256 _balanceAfter = _balanceOf(token, _receiver);

        if (_balanceAfter < _balanceBefore + _amount) revert Errors.TransferInsufficient();
        _amountReceived = _balanceAfter - _balanceBefore;
    }

    /// @notice Executes Permit2 transferFrom and validates receiver balance increase
    /// @param  token         address               The token to transfer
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
        
        // Permit2 transferFrom via low-level call
        (bool success, ) = permit2.call(
            abi.encodeWithSignature(
                "permitTransferFrom((address,uint256),uint256,uint256,(address,uint256),address,bytes)",
                address(token),
                _amount,
                _nonce,
                _deadline,
                _receiver,
                _amount,
                _owner,
                _signature
            )
        );
        if (!success) revert Errors.TransferInsufficient();
        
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
        
        // Call enter on share token
        (bool success, ) = shareToken.call(
            abi.encodeWithSignature(
                "enter(address,address,uint256,address,uint256)",
                address(this),
                address(assetToken),
                _assets,
                _receiver,
                _shares
            )
        );
        if (!success) revert Errors.TransferInsufficient();
        
        uint256 _balanceAfter = _balanceOf(shareToken, _receiver);

        if (_balanceAfter < _balanceBefore + _shares) revert Errors.TransferInsufficient();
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
        
        // Call exit on share token
        (bool success, ) = shareToken.call(
            abi.encodeWithSignature(
                "exit(address,address,uint256,address,uint256)",
                _receiver,
                address(assetToken),
                _assets,
                address(this),
                _shares
            )
        );
        if (!success) revert Errors.TransferInsufficient();
        
        uint256 _balanceAfter = _balanceOf(assetToken, _receiver);

        if (_balanceAfter < _balanceBefore + _assets) revert Errors.TransferInsufficient();
        _amountReceived = _balanceAfter - _balanceBefore;
    }

    /// @notice Internal helper to get token balance
    function _balanceOf(address token, address account) internal view returns (uint256) {
        (bool success, bytes memory data) = token.staticcall(
            abi.encodeWithSignature("balanceOf(address)", account)
        );
        if (!success || data.length < 32) return 0;
        return abi.decode(data, (uint256));
    }

    /// @notice Internal helper for safe transfer
    function _safeTransfer(address token, address to, uint256 amount) internal {
        (bool success, ) = token.call(
            abi.encodeWithSignature("transfer(address,uint256)", to, amount)
        );
        if (!success) revert Errors.TransferInsufficient();
    }

    /// @notice Internal helper for safe transferFrom
    function _safeTransferFrom(address token, address from, address to, uint256 amount) internal {
        (bool success, ) = token.call(
            abi.encodeWithSignature("transferFrom(address,address,uint256)", from, to, amount)
        );
        if (!success) revert Errors.TransferInsufficient();
    }
}