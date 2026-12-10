// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

type BalanceDelta is int256;

using {add as +, sub as -, eq as ==, neq as !=} for BalanceDelta global;
using BalanceDeltaLibrary for BalanceDelta global;

function toBalanceDelta(int128 _amount0, int128 _amount1) pure returns (BalanceDelta balanceDelta) {
    int256 a0 = int256(_amount0);
    int256 a1 = int256(_amount1);
    int256 mask = (int256(1) << 128) - 1;
    int256 packed = (a0 << 128) | (a1 & mask);
    balanceDelta = BalanceDelta.wrap(packed);
}

function add(BalanceDelta a, BalanceDelta b) pure returns (BalanceDelta) {
    int128 a0 = BalanceDeltaLibrary.amount0(a);
    int128 a1 = BalanceDeltaLibrary.amount1(a);
    int128 b0 = BalanceDeltaLibrary.amount0(b);
    int128 b1 = BalanceDeltaLibrary.amount1(b);
    return toBalanceDelta(a0 + b0, a1 + b1);
}

function sub(BalanceDelta a, BalanceDelta b) pure returns (BalanceDelta) {
    int128 a0 = BalanceDeltaLibrary.amount0(a);
    int128 a1 = BalanceDeltaLibrary.amount1(a);
    int128 b0 = BalanceDeltaLibrary.amount0(b);
    int128 b1 = BalanceDeltaLibrary.amount1(b);
    return toBalanceDelta(a0 - b0, a1 - b1);
}

function eq(BalanceDelta a, BalanceDelta b) pure returns (bool) {
    return BalanceDelta.unwrap(a) == BalanceDelta.unwrap(b);
}

function neq(BalanceDelta a, BalanceDelta b) pure returns (bool) {
    return BalanceDelta.unwrap(a) != BalanceDelta.unwrap(b);
}

library BalanceDeltaLibrary {
    BalanceDelta public constant ZERO_DELTA = BalanceDelta.wrap(0);

    function amount0(BalanceDelta balanceDelta) internal pure returns (int128 _amount0) {
        int256 val = BalanceDelta.unwrap(balanceDelta);
        _amount0 = int128(val >> 128);
    }

    function amount1(BalanceDelta balanceDelta) internal pure returns (int128 _amount1) {
        int256 val = BalanceDelta.unwrap(balanceDelta);
        int256 lower = val & ((int256(1) << 128) - 1);
        if (lower >= (int256(1) << 127)) {
            lower -= (int256(1) << 128);
        }
        _amount1 = int128(lower);
    }
}