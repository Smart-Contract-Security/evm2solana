// SPDX-License-Identifier: MIT

library SafeCast {
    function toInt128(int256 value) internal pure returns (int128) {
        require(value >= type(int128).min && value <= type(int128).max);
        return int128(value);
    }
}

/// @dev Two `int128` values packed into a single `int256` where the upper 128 bits represent the amount0
/// and the lower 128 bits represent the amount1.
type BalanceDelta is int256;

using {add as +, sub as -, eq as ==, neq as !=} for BalanceDelta global;
using BalanceDeltaLibrary for BalanceDelta global;
using SafeCast for int256;

function toBalanceDelta(int128 _amount0, int128 _amount1) pure returns (BalanceDelta balanceDelta) {
    int256 a0 = int256(_amount0);
    int256 a1 = int256(_amount1);
    int256 mask = (int256(1) << 128) - 1;
    balanceDelta = BalanceDelta.wrap((a0 << 128) | (a1 & mask));
}

function add(BalanceDelta a, BalanceDelta b) pure returns (BalanceDelta) {
    int128 a0 = BalanceDeltaLibrary.amount0(a);
    int128 a1 = BalanceDeltaLibrary.amount1(a);
    int128 b0 = BalanceDeltaLibrary.amount0(b);
    int128 b1 = BalanceDeltaLibrary.amount1(b);
    int256 res0 = int256(a0) + int256(b0);
    int256 res1 = int256(a1) + int256(b1);
    return toBalanceDelta(res0.toInt128(), res1.toInt128());
}

function sub(BalanceDelta a, BalanceDelta b) pure returns (BalanceDelta) {
    int128 a0 = BalanceDeltaLibrary.amount0(a);
    int128 a1 = BalanceDeltaLibrary.amount1(a);
    int128 b0 = BalanceDeltaLibrary.amount0(b);
    int128 b1 = BalanceDeltaLibrary.amount1(b);
    int256 res0 = int256(a0) - int256(b0);
    int256 res1 = int256(a1) - int256(b1);
    return toBalanceDelta(res0.toInt128(), res1.toInt128());
}

function eq(BalanceDelta a, BalanceDelta b) pure returns (bool) {
    return BalanceDelta.unwrap(a) == BalanceDelta.unwrap(b);
}

function neq(BalanceDelta a, BalanceDelta b) pure returns (bool) {
    return BalanceDelta.unwrap(a) != BalanceDelta.unwrap(b);
}

/// @notice Library for getting the amount0 and amount1 deltas from the BalanceDelta type
library BalanceDeltaLibrary {
    /// @notice A BalanceDelta of 0
    BalanceDelta public constant ZERO_DELTA = BalanceDelta.wrap(0);

    function amount0(BalanceDelta balanceDelta) internal pure returns (int128 _amount0) {
        int256 val = BalanceDelta.unwrap(balanceDelta);
        _amount0 = int128(val >> 128);
    }

    function amount1(BalanceDelta balanceDelta) internal pure returns (int128 _amount1) {
        int256 val = BalanceDelta.unwrap(balanceDelta);
        int256 mask = (int256(1) << 128) - 1;
        int256 lower = val & mask;
        if (lower >= (int256(1) << 127)) {
            lower = lower - (int256(1) << 128);
        }
        _amount1 = int128(lower);
    }
}