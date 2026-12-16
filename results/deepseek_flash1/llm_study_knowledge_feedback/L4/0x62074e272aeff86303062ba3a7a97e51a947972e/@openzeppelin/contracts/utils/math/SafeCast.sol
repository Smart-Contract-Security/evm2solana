library SafeCast {
    function toUint248(uint256 value) internal pure returns (uint248) {
        assert(value <= type(uint248).max);
        return uint248(value);
    }

    function toUint240(uint256 value) internal pure returns (uint240) {
        assert(value <= type(uint240).max);
        return uint240(value);
    }

    function toUint232(uint256 value) internal pure returns (uint232) {
        assert(value <= type(uint232).max);
        return uint232(value);
    }

    function toUint224(uint256 value) internal pure returns (uint224) {
        assert(value <= type(uint224).max);
        return uint224(value);
    }

    function toUint216(uint256 value) internal pure returns (uint216) {
        assert(value <= type(uint216).max);
        return uint216(value);
    }

    function toUint208(uint256 value) internal pure returns (uint208) {
        assert(value <= type(uint208).max);
        return uint208(value);
    }

    function toUint200(uint256 value) internal pure returns (uint200) {
        assert(value <= type(uint200).max);
        return uint200(value);
    }

    function toUint192(uint256 value) internal pure returns (uint192) {
        assert(value <= type(uint192).max);
        return uint192(value);
    }

    function toUint184(uint256 value) internal pure returns (uint184) {
        assert(value <= type(uint184).max);
        return uint184(value);
    }

    function toUint176(uint256 value) internal pure returns (uint176) {
        assert(value <= type(uint176).max);
        return uint176(value);
    }

    function toUint168(uint256 value) internal pure returns (uint168) {
        assert(value <= type(uint168).max);
        return uint168(value);
    }

    function toUint160(uint256 value) internal pure returns (uint160) {
        assert(value <= type(uint160).max);
        return uint160(value);
    }

    function toUint152(uint256 value) internal pure returns (uint152) {
        assert(value <= type(uint152).max);
        return uint152(value);
    }

    function toUint144(uint256 value) internal pure returns (uint144) {
        assert(value <= type(uint144).max);
        return uint144(value);
    }

    function toUint136(uint256 value) internal pure returns (uint136) {
        assert(value <= type(uint136).max);
        return uint136(value);
    }

    function toUint128(uint256 value) internal pure returns (uint128) {
        assert(value <= type(uint128).max);
        return uint128(value);
    }

    function toUint120(uint256 value) internal pure returns (uint120) {
        assert(value <= type(uint120).max);
        return uint120(value);
    }

    function toUint112(uint256 value) internal pure returns (uint112) {
        assert(value <= type(uint112).max);
        return uint112(value);
    }

    function toUint104(uint256 value) internal pure returns (uint104) {
        assert(value <= type(uint104).max);
        return uint104(value);
    }

    function toUint96(uint256 value) internal pure returns (uint96) {
        assert(value <= type(uint96).max);
        return uint96(value);
    }

    function toUint88(uint256 value) internal pure returns (uint88) {
        assert(value <= type(uint88).max);
        return uint88(value);
    }

    function toUint80(uint256 value) internal pure returns (uint80) {
        assert(value <= type(uint80).max);
        return uint80(value);
    }

    function toUint72(uint256 value) internal pure returns (uint72) {
        assert(value <= type(uint72).max);
        return uint72(value);
    }

    function toUint64(uint256 value) internal pure returns (uint64) {
        assert(value <= type(uint64).max);
        return uint64(value);
    }

    function toUint56(uint256 value) internal pure returns (uint56) {
        assert(value <= type(uint56).max);
        return uint56(value);
    }

    function toUint48(uint256 value) internal pure returns (uint48) {
        assert(value <= type(uint48).max);
        return uint48(value);
    }

    function toUint40(uint256 value) internal pure returns (uint40) {
        assert(value <= type(uint40).max);
        return uint40(value);
    }

    function toUint32(uint256 value) internal pure returns (uint32) {
        assert(value <= type(uint32).max);
        return uint32(value);
    }

    function toUint24(uint256 value) internal pure returns (uint24) {
        assert(value <= type(uint24).max);
        return uint24(value);
    }

    function toUint16(uint256 value) internal pure returns (uint16) {
        assert(value <= type(uint16).max);
        return uint16(value);
    }

    function toUint8(uint256 value) internal pure returns (uint8) {
        assert(value <= type(uint8).max);
        return uint8(value);
    }

    function toUint256(int256 value) internal pure returns (uint256) {
        assert(value >= 0);
        return uint256(value);
    }

    function toInt248(int256 value) internal pure returns (int248 downcasted) {
        downcasted = int248(value);
        assert(downcasted == value);
    }

    function toInt240(int256 value) internal pure returns (int240 downcasted) {
        downcasted = int240(value);
        assert(downcasted == value);
    }

    function toInt232(int256 value) internal pure returns (int232 downcasted) {
        downcasted = int232(value);
        assert(downcasted == value);
    }

    function toInt224(int256 value) internal pure returns (int224 downcasted) {
        downcasted = int224(value);
        assert(downcasted == value);
    }

    function toInt216(int256 value) internal pure returns (int216 downcasted) {
        downcasted = int216(value);
        assert(downcasted == value);
    }

    function toInt208(int256 value) internal pure returns (int208 downcasted) {
        downcasted = int208(value);
        assert(downcasted == value);
    }

    function toInt200(int256 value) internal pure returns (int200 downcasted) {
        downcasted = int200(value);
        assert(downcasted == value);
    }

    function toInt192(int256 value) internal pure returns (int192 downcasted) {
        downcasted = int192(value);
        assert(downcasted == value);
    }

    function toInt184(int256 value) internal pure returns (int184 downcasted) {
        downcasted = int184(value);
        assert(downcasted == value);
    }

    function toInt176(int256 value) internal pure returns (int176 downcasted) {
        downcasted = int176(value);
        assert(downcasted == value);
    }

    function toInt168(int256 value) internal pure returns (int168 downcasted) {
        downcasted = int168(value);
        assert(downcasted == value);
    }

    function toInt160(int256 value) internal pure returns (int160 downcasted) {
        downcasted = int160(value);
        assert(downcasted == value);
    }

    function toInt152(int256 value) internal pure returns (int152 downcasted) {
        downcasted = int152(value);
        assert(downcasted == value);
    }

    function toInt144(int256 value) internal pure returns (int144 downcasted) {
        downcasted = int144(value);
        assert(downcasted == value);
    }

    function toInt136(int256 value) internal pure returns (int136 downcasted) {
        downcasted = int136(value);
        assert(downcasted == value);
    }

    function toInt128(int256 value) internal pure returns (int128 downcasted) {
        downcasted = int128(value);
        assert(downcasted == value);
    }

    function toInt120(int256 value) internal pure returns (int120 downcasted) {
        downcasted = int120(value);
        assert(downcasted == value);
    }

    function toInt112(int256 value) internal pure returns (int112 downcasted) {
        downcasted = int112(value);
        assert(downcasted == value);
    }

    function toInt104(int256 value) internal pure returns (int104 downcasted) {
        downcasted = int104(value);
        assert(downcasted == value);
    }

    function toInt96(int256 value) internal pure returns (int96 downcasted) {
        downcasted = int96(value);
        assert(downcasted == value);
    }

    function toInt88(int256 value) internal pure returns (int88 downcasted) {
        downcasted = int88(value);
        assert(downcasted == value);
    }

    function toInt80(int256 value) internal pure returns (int80 downcasted) {
        downcasted = int80(value);
        assert(downcasted == value);
    }

    function toInt72(int256 value) internal pure returns (int72 downcasted) {
        downcasted = int72(value);
        assert(downcasted == value);
    }

    function toInt64(int256 value) internal pure returns (int64 downcasted) {
        downcasted = int64(value);
        assert(downcasted == value);
    }

    function toInt56(int256 value) internal pure returns (int56 downcasted) {
        downcasted = int56(value);
        assert(downcasted == value);
    }

    function toInt48(int256 value) internal pure returns (int48 downcasted) {
        downcasted = int48(value);
        assert(downcasted == value);
    }

    function toInt40(int256 value) internal pure returns (int40 downcasted) {
        downcasted = int40(value);
        assert(downcasted == value);
    }

    function toInt32(int256 value) internal pure returns (int32 downcasted) {
        downcasted = int32(value);
        assert(downcasted == value);
    }

    function toInt24(int256 value) internal pure returns (int24 downcasted) {
        downcasted = int24(value);
        assert(downcasted == value);
    }

    function toInt16(int256 value) internal pure returns (int16 downcasted) {
        downcasted = int16(value);
        assert(downcasted == value);
    }

    function toInt8(int256 value) internal pure returns (int8 downcasted) {
        downcasted = int8(value);
        assert(downcasted == value);
    }

    function toInt256(uint256 value) internal pure returns (int256) {
        assert(value <= uint256(type(int256).max));
        return int256(value);
    }

    function toUint(bool b) internal pure returns (uint256 u) {
        u = b ? 1 : 0;
    }
}