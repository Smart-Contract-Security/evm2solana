// SPDX-License-Identifier: BSD-3-Clause

/**
 * @title Exponential module for storing fixed-precision decimals
 * @author Moonwell
 * @notice Exp is a struct which stores decimals with a fixed precision of 18 decimal places.
 *         Thus, if we wanted to store the 5.1, mantissa would store 5.1e18. That is:
 *         `Exp({mantissa: 5100000000000000000})`.
 */
contract ExponentialNoError {
    uint256 constant expScale = 1e18;
    uint256 constant doubleScale = 1e36;
    uint256 constant halfExpScale = expScale / 2;
    uint256 constant mantissaOne = expScale;

    struct Exp {
        uint256 mantissa;
    }

    struct Double {
        uint256 mantissa;
    }

    /**
     * @dev Truncates the given exp to a whole number value.
     *      For example, truncate(Exp{mantissa: 15 * expScale}) = 15
     */
    function truncate(Exp memory exp) internal pure returns (uint256) {
        // Note: We are not using careful math here as we're performing a division that cannot fail
        return exp.mantissa / expScale;
    }

    /**
     * @dev Multiply an Exp by a scalar, then truncate to return an unsigned integer.
     */
    function mul_ScalarTruncate(
        Exp memory a,
        uint256 scalar
    ) internal pure returns (uint256) {
        Exp memory product = mul_ExpScalar(a, scalar);
        return truncate(product);
    }

    /**
     * @dev Multiply an Exp by a scalar, truncate, then add an to an unsigned integer, returning an unsigned integer.
     */
    function mul_ScalarTruncateAddUInt(
        Exp memory a,
        uint256 scalar,
        uint256 addend
    ) internal pure returns (uint256) {
        Exp memory product = mul_ExpScalar(a, scalar);
        return add_UInt(truncate(product), addend);
    }

    /**
     * @dev Checks if first Exp is less than second Exp.
     */
    function lessThanExp(
        Exp memory left,
        Exp memory right
    ) internal pure returns (bool) {
        return left.mantissa < right.mantissa;
    }

    /**
     * @dev Checks if left Exp <= right Exp.
     */
    function lessThanOrEqualExp(
        Exp memory left,
        Exp memory right
    ) internal pure returns (bool) {
        return left.mantissa <= right.mantissa;
    }

    /**
     * @dev Checks if left Exp > right Exp.
     */
    function greaterThanExp(
        Exp memory left,
        Exp memory right
    ) internal pure returns (bool) {
        return left.mantissa > right.mantissa;
    }

    /**
     * @dev returns true if Exp is exactly zero
     */
    function isZeroExp(Exp memory value) internal pure returns (bool) {
        return value.mantissa == 0;
    }

    function safe224(
        uint256 n,
        string memory errorMessage
    ) internal pure returns (uint224) {
        require(n < 2 ** 224, errorMessage);
        return uint224(n);
    }

    function safe32(
        uint256 n,
        string memory errorMessage
    ) internal pure returns (uint32) {
        require(n < 2 ** 32, errorMessage);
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
        return Double({mantissa: add_UInt(a.mantissa, b.mantissa)});
    }

    function add_UInt(uint256 a, uint256 b) internal pure returns (uint256) {
        return add_UIntMsg(a, b, "addition overflow");
    }

    function add_UIntMsg(
        uint256 a,
        uint256 b,
        string memory errorMessage
    ) internal pure returns (uint256) {
        uint256 c = a + b;
        require(c >= a, errorMessage);
        return c;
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
        return Double({mantissa: sub_UInt(a.mantissa, b.mantissa)});
    }

    function sub_UInt(uint256 a, uint256 b) internal pure returns (uint256) {
        return sub_UIntMsg(a, b, "subtraction underflow");
    }

    function sub_UIntMsg(
        uint256 a,
        uint256 b,
        string memory errorMessage
    ) internal pure returns (uint256) {
        require(b <= a, errorMessage);
        return a - b;
    }

    function mul_Exp(
        Exp memory a,
        Exp memory b
    ) internal pure returns (Exp memory) {
        return Exp({mantissa: mul_UInt(a.mantissa, b.mantissa) / expScale});
    }

    function mul_ExpScalar(Exp memory a, uint256 b) internal pure returns (Exp memory) {
        return Exp({mantissa: mul_UInt(a.mantissa, b)});
    }

    function mul_UIntExp(uint256 a, Exp memory b) internal pure returns (uint256) {
        return mul_UInt(a, b.mantissa) / expScale;
    }

    function mul_Double(
        Double memory a,
        Double memory b
    ) internal pure returns (Double memory) {
        return Double({mantissa: mul_UInt(a.mantissa, b.mantissa) / doubleScale});
    }

    function mul_DoubleScalar(
        Double memory a,
        uint256 b
    ) internal pure returns (Double memory) {
        return Double({mantissa: mul_UInt(a.mantissa, b)});
    }

    function mul_UIntDouble(uint256 a, Double memory b) internal pure returns (uint256) {
        return mul_UInt(a, b.mantissa) / doubleScale;
    }

    function mul_UInt(uint256 a, uint256 b) internal pure returns (uint256) {
        return mul_UIntMsg(a, b, "multiplication overflow");
    }

    function mul_UIntMsg(
        uint256 a,
        uint256 b,
        string memory errorMessage
    ) internal pure returns (uint256) {
        if (a == 0 || b == 0) {
            return 0;
        }
        uint256 c = a * b;
        require(c / a == b, errorMessage);
        return c;
    }

    function div_Exp(
        Exp memory a,
        Exp memory b
    ) internal pure returns (Exp memory) {
        return Exp({mantissa: div_UInt(mul_UInt(a.mantissa, expScale), b.mantissa)});
    }

    function div_ExpScalar(Exp memory a, uint256 b) internal pure returns (Exp memory) {
        return Exp({mantissa: div_UInt(a.mantissa, b)});
    }

    function div_UIntExp(uint256 a, Exp memory b) internal pure returns (uint256) {
        return div_UInt(mul_UInt(a, expScale), b.mantissa);
    }

    function div_Double(
        Double memory a,
        Double memory b
    ) internal pure returns (Double memory) {
        return
            Double({mantissa: div_UInt(mul_UInt(a.mantissa, doubleScale), b.mantissa)});
    }

    function div_DoubleScalar(
        Double memory a,
        uint256 b
    ) internal pure returns (Double memory) {
        return Double({mantissa: div_UInt(a.mantissa, b)});
    }

    function div_UIntDouble(uint256 a, Double memory b) internal pure returns (uint256) {
        return div_UInt(mul_UInt(a, doubleScale), b.mantissa);
    }

    function div_UInt(uint256 a, uint256 b) internal pure returns (uint256) {
        return div_UIntMsg(a, b, "divide by zero");
    }

    function div_UIntMsg(
        uint256 a,
        uint256 b,
        string memory errorMessage
    ) internal pure returns (uint256) {
        require(b > 0, errorMessage);
        return a / b;
    }

    function fraction(uint256 a, uint256 b) internal pure returns (Double memory) {
        return Double({mantissa: div_UInt(mul_UInt(a, doubleScale), b)});
    }
}