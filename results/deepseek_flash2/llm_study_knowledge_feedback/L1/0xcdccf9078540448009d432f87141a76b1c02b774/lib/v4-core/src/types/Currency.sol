// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

import {IERC20Minimal} from "../interfaces/external/IERC20Minimal.sol";
import {CustomRevert} from "../libraries/CustomRevert.sol";

type Currency is address;

using {greaterThan as >, lessThan as <, greaterThanOrEqualTo as >=, equals as ==} for Currency global;
using CurrencyLibrary for Currency global;

function equals(Currency currency, Currency other) pure returns (bool) {
    return Currency.unwrap(currency) == Currency.unwrap(other);
}

function greaterThan(Currency currency, Currency other) pure returns (bool) {
    return Currency.unwrap(currency) > Currency.unwrap(other);
}

function lessThan(Currency currency, Currency other) pure returns (bool) {
    return Currency.unwrap(currency) < Currency.unwrap(other);
}

function greaterThanOrEqualTo(Currency currency, Currency other) pure returns (bool) {
    return Currency.unwrap(currency) >= Currency.unwrap(other);
}

/// @title CurrencyLibrary
/// @dev This library allows for transferring and holding native tokens and ERC20 tokens
library CurrencyLibrary {
    /// @notice Additional context for ERC-7751 wrapped error when a native transfer fails
    error NativeTransferFailed();

    /// @notice Additional context for ERC-7751 wrapped error when an ERC20 transfer fails
    error ERC20TransferFailed();

    /// @notice A constant to represent the native currency
    Currency public constant ADDRESS_ZERO = Currency.wrap(address(0));

    function transfer(Currency currency, address to, uint256 amount) internal {
        // altered from https://github.com/transmissions11/solmate/blob/44a9963d4c78111f77caa0e65d677b8b46d6f2e6/src/utils/SafeTransferLib.sol
        // modified custom error selectors

        bool success;
        if (currency.isAddressZero()) {
            // Native transfer on Solana - transfer lamports
            // This requires the recipient account to be passed as an account
            // For simplicity, we use a system call to transfer lamports
            // Note: This is a simplified version - in practice you'd need the recipient account
            // and the program's account to sign the transaction
            success = _transferNative(to, amount);
            // revert with NativeTransferFailed, containing the bubbled up error as an argument
            if (!success) {
                CustomRevert.bubbleUpAndRevertWith(to, bytes4(0), NativeTransferFailed.selector);
            }
        } else {
            // ERC20 transfer on Solana - this would use SPL Token program
            // For now, we'll call the token program's transfer instruction
            // This requires the token accounts to be passed as accounts
            success = _transferERC20(currency, to, amount);
            // revert with ERC20TransferFailed, containing the bubbled up error as an argument
            if (!success) {
                CustomRevert.bubbleUpAndRevertWith(
                    Currency.unwrap(currency), IERC20Minimal.transfer.selector, ERC20TransferFailed.selector
                );
            }
        }
    }

    function balanceOfSelf(Currency currency) internal view returns (uint256) {
        if (currency.isAddressZero()) {
            // On Solana, get the balance of the program account
            return _getProgramBalance();
        } else {
            return IERC20Minimal(Currency.unwrap(currency)).balanceOf(address(this));
        }
    }

    function balanceOf(Currency currency, address owner) internal view returns (uint256) {
        if (currency.isAddressZero()) {
            // On Solana, get the balance of the owner account
            return _getAccountBalance(owner);
        } else {
            return IERC20Minimal(Currency.unwrap(currency)).balanceOf(owner);
        }
    }

    function isAddressZero(Currency currency) internal pure returns (bool) {
        return Currency.unwrap(currency) == Currency.unwrap(ADDRESS_ZERO);
    }

    function toId(Currency currency) internal pure returns (uint256) {
        return uint160(Currency.unwrap(currency));
    }

    // If the upper 12 bytes are non-zero, they will be zero-ed out
    // Therefore, fromId() and toId() are not inverses of each other
    function fromId(uint256 id) internal pure returns (Currency) {
        return Currency.wrap(address(uint160(id)));
    }

    // Helper functions for Solana-specific operations
    function _transferNative(address to, uint256 amount) private returns (bool) {
        // On Solana, native token transfers require the system program
        // This is a placeholder - actual implementation would need account annotations
        // and would use the system program's transfer instruction
        // For now, return false to indicate failure
        return false;
    }

    function _transferERC20(Currency currency, address to, uint256 amount) private returns (bool) {
        // On Solana, ERC20 transfers would use the SPL Token program
        // This is a placeholder - actual implementation would need account annotations
        // and would use the token program's transfer instruction
        // For now, return false to indicate failure
        return false;
    }

    function _getProgramBalance() private view returns (uint256) {
        // On Solana, get the balance of the program account
        // This would require accessing the AccountInfo structure
        // For now, return 0
        return 0;
    }

    function _getAccountBalance(address owner) private view returns (uint256) {
        // On Solana, get the balance of an account
        // This would require accessing the AccountInfo structure
        // For now, return 0
        return 0;
    }
}