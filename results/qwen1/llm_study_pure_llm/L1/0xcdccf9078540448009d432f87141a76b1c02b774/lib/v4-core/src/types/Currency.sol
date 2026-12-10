// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

type Currency is address;

using {greaterThan as >, lessThan as <, greaterThanOrEqualTo as >=, equals as ==} for Currency global;
using CurrencyLibrary for Currency global;

function equals(Currency currency, Currency other) pure returns (bool) {
    return Currency.unwrap(currency) == Currency.unwrap(other);
}

function greaterThan(Currency currency, Currency other) pure returns (bool) {
    return uint160(Currency.unwrap(currency)) > uint160(Currency.unwrap(other));
}

function lessThan(Currency currency, Currency other) pure returns (bool) {
    return uint160(Currency.unwrap(currency)) < uint160(Currency.unwrap(other));
}

function greaterThanOrEqualTo(Currency currency, Currency other) pure returns (bool) {
    return uint160(Currency.unwrap(currency)) >= uint160(Currency.unwrap(other));
}

interface IERC20Minimal {
    function transfer(address to, uint256 amount) external returns (bool);
    function balanceOf(address owner) external view returns (uint256);
}

library CurrencyLibrary {
    error NativeTransferFailed();
    error ERC20TransferFailed();

    Currency public constant ADDRESS_ZERO = Currency.wrap(address(0));

    function transfer(Currency currency, address to, uint256 amount) internal {
        if (currency.isAddressZero()) {
            bool success = payable(to).send(amount);
            if (!success) {
                revert NativeTransferFailed();
            }
        } else {
            bool success = IERC20Minimal(Currency.unwrap(currency)).transfer(to, amount);
            if (!success) {
                revert ERC20TransferFailed();
            }
        }
    }

    function balanceOfSelf(Currency currency) internal view returns (uint256) {
        if (currency.isAddressZero()) {
            return address(this).balance;
        } else {
            return IERC20Minimal(Currency.unwrap(currency)).balanceOf(address(this));
        }
    }

    function balanceOf(Currency currency, address owner) internal view returns (uint256) {
        if (currency.isAddressZero()) {
            return owner.balance;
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

    function fromId(uint256 id) internal pure returns (Currency) {
        return Currency.wrap(address(uint160(id)));
    }
}