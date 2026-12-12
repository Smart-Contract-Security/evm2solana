// SPDX-License-Identifier: MIT

type BeforeSwapDelta is int256;

function toBeforeSwapDelta(int128 deltaSpecified, int128 deltaUnspecified)
    pure
    returns (BeforeSwapDelta beforeSwapDelta)
{
    beforeSwapDelta = BeforeSwapDelta.wrap((int256(deltaSpecified) << 128) | (int256(deltaUnspecified) & ((int256(1) << 128) - 1)));
}

library BeforeSwapDeltaLibrary {
    BeforeSwapDelta public constant ZERO_DELTA = BeforeSwapDelta.wrap(0);

    function getSpecifiedDelta(BeforeSwapDelta delta) internal pure returns (int128 deltaSpecified) {
        deltaSpecified = int128(BeforeSwapDelta.unwrap(delta) >> 128);
    }

    function getUnspecifiedDelta(BeforeSwapDelta delta) internal pure returns (int128 deltaUnspecified) {
        deltaUnspecified = int128(BeforeSwapDelta.unwrap(delta));
    }
}