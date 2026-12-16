// SPDX-License-Identifier: MIT
// OpenZeppelin Contracts (last updated v5.5.0) (utils/types/Time.sol)

pragma solidity ^0.8.20;

library Math {
    function max(uint256 a, uint256 b) internal pure returns (uint256) {
        return a > b ? a : b;
    }
}

library SafeCast {
    function toUint48(uint256 value) internal pure returns (uint48) {
        require(value <= type(uint48).max, "SafeCast: value doesn't fit in 48 bits");
        return uint48(value);
    }
}

library Time {
    using Time for *;

    struct Delay {
        uint112 _value;
    }

    function timestamp() internal view returns (uint48) {
        return SafeCast.toUint48(block.timestamp);
    }

    function blockNumber() internal view returns (uint48) {
        return SafeCast.toUint48(block.number);
    }

    function wrap(uint112 raw) internal pure returns (Delay memory) {
        return Delay({_value: raw});
    }

    function unwrap(Delay memory self) internal pure returns (uint112) {
        return self._value;
    }

    function toDelay(uint32 duration) internal pure returns (Delay memory) {
        return wrap(duration);
    }

    function _getFullAt(
        Delay memory self,
        uint48 timepoint
    ) private pure returns (uint32 valueBefore, uint32 valueAfter, uint48 effect) {
        (valueBefore, valueAfter, effect) = unpack(self);
        if (effect <= timepoint) {
            return (valueAfter, 0, 0);
        } else {
            return (valueBefore, valueAfter, effect);
        }
    }

    function getFull(Delay memory self) internal view returns (uint32 valueBefore, uint32 valueAfter, uint48 effect) {
        return _getFullAt(self, timestamp());
    }

    function get(Delay memory self) internal view returns (uint32) {
        (uint32 delay, , ) = getFull(self);
        return delay;
    }

    function withUpdate(
        Delay memory self,
        uint32 newValue,
        uint32 minSetback
    ) internal view returns (Delay memory updatedDelay, uint48 effect) {
        uint32 value = get(self);
        uint32 setback = uint32(Math.max(minSetback, value > newValue ? value - newValue : 0));
        effect = timestamp() + setback;
        return (pack(value, newValue, effect), effect);
    }

    function unpack(Delay memory self) internal pure returns (uint32 valueBefore, uint32 valueAfter, uint48 effect) {
        uint112 raw = unwrap(self);

        valueAfter = uint32(raw);
        valueBefore = uint32(raw >> 32);
        effect = uint48(raw >> 64);

        return (valueBefore, valueAfter, effect);
    }

    function pack(uint32 valueBefore, uint32 valueAfter, uint48 effect) internal pure returns (Delay memory) {
        return wrap((uint112(effect) << 64) | (uint112(valueBefore) << 32) | uint112(valueAfter));
    }
}