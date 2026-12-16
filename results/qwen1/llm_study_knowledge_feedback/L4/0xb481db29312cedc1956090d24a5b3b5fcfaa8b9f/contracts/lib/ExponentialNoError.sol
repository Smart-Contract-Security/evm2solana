// SPDX-License-Identifier: BSD-3-Clause

@program_id("Exponentia1NoError1111111111111111111111111")
contract ExponentialNoError {
    uint64 constant expScale = 1000000000000000000;
    uint128 constant doubleScale = 1000000000000000000000000000000000000;

    struct Exp {
        uint64 mantissa;
    }

    struct Double {
        uint128 mantissa;
    }

    function truncate(Exp memory exp) internal pure returns (uint64) {
        return exp.mantissa / expScale;
    }

    function mul_ScalarTruncate(
        Exp memory a,
        uint64 scalar
    ) internal pure returns (uint64) {
        Exp memory product = mul_ExpScalar(a, scalar);
        return truncate(product);
    }

    function mul_ScalarTruncateAddUInt(
        Exp memory a,
        uint64 scalar,
        uint64 addend
    ) internal pure returns (uint64) {
        Exp memory product = mul_ExpScalar(a, scalar);
        return add_UInt(truncate(product), addend);
    }

    function lessThanExp(
        Exp memory left,
        Exp memory right
    ) internal pure returns (bool) {
        return left.mantissa < right.mantissa;
    }

    function lessThanOrEqualExp(
        Exp memory left,
        Exp memory right
    ) internal pure returns (bool) {
        return left.mantissa <= right.mantissa;
    }

    function greaterThanExp(
        Exp memory left,
        Exp memory right
    ) internal pure returns (bool) {
        return left.mantissa > right.mantissa;
    }

    function isZeroExp(Exp memory value) internal pure returns (bool) {
        return value.mantissa == 0;
    }

    function safe224(
        uint64 n
    ) internal pure returns (uint64) {
        require(n < (uint64(1) << 56));
        return n;
    }

    function safe32(
        uint64 n
    ) internal pure returns (uint32) {
        require(n < (uint64(1) << 32));
        return uint32(n);
    }

    function add_Exp(
        Exp memory a,
        Exp memory b
    ) internal pure returns (Exp memory) {
        return Exp({mantissa: add_UInt(a.mantissa, b.mantissa)});
    }

    function add_Double(
        Double memory a,
        Double memory b
    ) internal pure returns (Double memory) {
        return Double({mantissa: add_UInt128(a.mantissa, b.mantissa)});
    }

    function add_UInt(uint64 a, uint64 b) internal pure returns (uint64) {
        return a + b;
    }

    function add_UInt128(uint128 a, uint128 b) internal pure returns (uint128) {
        return a + b;
    }

    function sub_Exp(
        Exp memory a,
        Exp memory b
    ) internal pure returns (Exp memory) {
        return Exp({mantissa: sub_UInt(a.mantissa, b.mantissa)});
    }

    function sub_Double(
        Double memory a,
        Double memory b
    ) internal pure returns (Double memory) {
        return Double({mantissa: sub_UInt128(a.mantissa, b.mantissa)});
    }

    function sub_UInt(uint64 a, uint64 b) internal pure returns (uint64) {
        return a - b;
    }

    function sub_UInt128(uint128 a, uint128 b) internal pure returns (uint128) {
        return a - b;
    }

    function mul_Exp(
        Exp memory a,
        Exp memory b
    ) internal pure returns (Exp memory) {
        return Exp({mantissa: uint64(mul_UInt128(uint128(a.mantissa), uint128(b.mantissa)) / uint128(expScale))});
    }

    function mul_ExpScalar(Exp memory a, uint64 b) internal pure returns (Exp memory) {
        return Exp({mantissa: mul_UInt(a.mantissa, b)});
    }

    function mul_ScalarExp(uint64 a, Exp memory b) internal pure returns (uint64) {
        return mul_UInt(a, b.mantissa) / expScale;
    }

    function mul_Double(
        Double memory a,
        Double memory b
    ) internal pure returns (Double memory) {
        return Double({mantissa: mul_UInt128(a.mantissa, b.mantissa) / doubleScale});
    }

    function mul_DoubleScalar(
        Double memory a,
        uint64 b
    ) internal pure returns (Double memory) {
        return Double({mantissa: mul_UInt128(a.mantissa, uint128(b))});
    }

    function mul_ScalarDouble(uint64 a, Double memory b) internal pure returns (uint64) {
        return uint64(mul_UInt128(uint128(a), b.mantissa) / doubleScale);
    }

    function mul_UInt(uint64 a, uint64 b) internal pure returns (uint64) {
        return a * b;
    }

    function mul_UInt128(uint128 a, uint128 b) internal pure returns (uint128) {
        return a * b;
    }

    function div_Exp(
        Exp memory a,
        Exp memory b
    ) internal pure returns (Exp memory) {
        return Exp({mantissa: uint64(div_UInt128(mul_UInt128(uint128(a.mantissa), uint128(expScale)), uint128(b.mantissa)))});
    }

    function div_ExpScalar(Exp memory a, uint64 b) internal pure returns (Exp memory) {
        return Exp({mantissa: div_UInt(a.mantissa, b)});
    }

    function div_ScalarExp(uint64 a, Exp memory b) internal pure returns (uint64) {
        return uint64(div_UInt128(mul_UInt128(uint128(a), uint128(expScale)), uint128(b.mantissa)));
    }

    function div_Double(
        Double memory a,
        Double memory b
    ) internal pure returns (Double memory) {
        return Double({mantissa: div_UInt128(mul_UInt128(a.mantissa, doubleScale), b.mantissa)});
    }

    function div_DoubleScalar(
        Double memory a,
        uint64 b
    ) internal pure returns (Double memory) {
        return Double({mantissa: div_UInt128(a.mantissa, uint128(b))});
    }

    function div_ScalarDouble(uint64 a, Double memory b) internal pure returns (uint64) {
        return uint64(div_UInt128(mul_UInt128(uint128(a), doubleScale), b.mantissa));
    }

    function div_UInt(uint64 a, uint64 b) internal pure returns (uint64) {
        return a / b;
    }

    function div_UInt128(uint128 a, uint128 b) internal pure returns (uint128) {
        return a / b;
    }

    function fraction(
        uint64 a,
        uint64 b
    ) internal pure returns (Double memory) {
        return Double({mantissa: div_UInt128(mul_UInt128(uint128(a), doubleScale), uint128(b))});
    }
}