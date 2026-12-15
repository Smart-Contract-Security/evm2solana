// SPDX-License-Identifier: BSD-3-Clause
pragma solidity 0.8.19;

/**
 * @title Exponential module for storing fixed-precision decimals
 * @author Moonwell
 * @notice Exp is a struct which stores decimals with a fixed precision of 18 decimal places.
 *         Thus, if we wanted to store the 5.1, mantissa would store 5.1e18. That is:
 *         `Exp({mantissa: 5100000000000000000})`.
 */
contract ExponentialNoError {
    uint constant expScale = 1e18;
    uint constant doubleScale = 1e36;
    uint constant halfExpScale = expScale / 2;
    uint constant mantissaOne = expScale;

    struct Exp {
        uint mantissa;
    }

    struct Double {
        uint mantissa;
    }

    /**
     * @dev Truncates the given exp to a whole number value.
     *      For example, truncate(Exp{mantissa: 15 * expScale}) = 15
     */
    function truncate(Exp memory exp) internal pure returns (uint) {
        // Note: We are not using careful math here as we're performing a division that cannot fail
        return exp.mantissa / expScale;
    }

    /**
     * @dev Multiply an Exp by a scalar, then truncate to return an unsigned integer.
     */
    function mul_ScalarTruncate(
        Exp memory a,
        uint scalar
    ) internal pure returns (uint) {
        Exp memory product = mul_(a, scalar);
        return truncate(product);
    }

    /**
     * @dev Multiply an Exp by a scalar, truncate, then add an to an unsigned integer, returning an unsigned integer.
     */
    function mul_ScalarTruncateAddUInt(
        Exp memory a,
        uint scalar,
        uint addend
    ) internal pure returns (uint) {
        Exp memory product = mul_(a, scalar);
        return add_(truncate(product), addend);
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
        uint n,
        string memory errorMessage
    ) internal pure returns (uint224) {
        require(n < 2 ** 224, errorMessage);
        return uint224(n);
    }

    function safe32(
        uint n,
        string memory errorMessage
    ) internal pure returns (uint32) {
        require(n < 2 ** 32, errorMessage);
        return uint32(n);
    }

    function add_Exp(
        Exp memory a,
        Exp memory b
    ) internal pure returns (Exp memory) {
        return Exp({mantissa: add_Uint(a.mantissa, b.mantissa)});
    }

    function add_Double(
        Double memory a,
        Double memory b
    ) internal pure returns (Double memory) {
        return Double({mantissa: add_Uint(a.mantissa, b.mantissa)});
    }

    function add_Uint(uint a, uint b) internal pure returns (uint) {
        return add_Uint(a, b, "addition overflow");
    }

    function add_Uint(
        uint a,
        uint b,
        string memory errorMessage
    ) internal pure returns (uint) {
        uint c = a + b;
        require(c >= a, errorMessage);
        return c;
    }

    function sub_Exp(
        Exp memory a,
        Exp memory b
    ) internal pure returns (Exp memory) {
        return Exp({mantissa: sub_Uint(a.mantissa, b.mantissa)});
    }

    function sub_Double(
        Double memory a,
        Double memory b
    ) internal pure returns (Double memory) {
        return Double({mantissa: sub_Uint(a.mantissa, b.mantissa)});
    }

    function sub_Uint(uint a, uint b) internal pure returns (uint) {
        return sub_Uint(a, b, "subtraction underflow");
    }

    function sub_Uint(
        uint a,
        uint b,
        string memory errorMessage
    ) internal pure returns (uint) {
        require(b <= a, errorMessage);
        return a - b;
    }

    function mul_Exp(
        Exp memory a,
        Exp memory b
    ) internal pure returns (Exp memory) {
        return Exp({mantissa: mul_Uint(a.mantissa, b.mantissa) / expScale});
    }

    function mul_ExpUint(Exp memory a, uint b) internal pure returns (Exp memory) {
        return Exp({mantissa: mul_Uint(a.mantissa, b)});
    }

    function mul_UintExp(uint a, Exp memory b) internal pure returns (uint) {
        return mul_Uint(a, b.mantissa) / expScale;
    }

    function mul_Double(
        Double memory a,
        Double memory b
    ) internal pure returns (Double memory) {
        return Double({mantissa: mul_Uint(a.mantissa, b.mantissa) / doubleScale});
    }

    function mul_DoubleUint(
        Double memory a,
        uint b
    ) internal pure returns (Double memory) {
        return Double({mantissa: mul_Uint(a.mantissa, b)});
    }

    function mul_UintDouble(uint a, Double memory b) internal pure returns (uint) {
        return mul_Uint(a, b.mantissa) / doubleScale;
    }

    function mul_Uint(uint a, uint b) internal pure returns (uint) {
        return mul_Uint(a, b, "multiplication overflow");
    }

    function mul_Uint(
        uint a,
        uint b,
        string memory errorMessage
    ) internal pure returns (uint) {
        if (a == 0 || b == 0) {
            return 0;
        }
        uint c = a * b;
        require(c / a == b, errorMessage);
        return c;
    }

    function div_Exp(
        Exp memory a,
        Exp memory b
    ) internal pure returns (Exp memory) {
        return Exp({mantissa: div_Uint(mul_Uint(a.mantissa, expScale), b.mantissa)});
    }

    function div_ExpUint(Exp memory a, uint b) internal pure returns (Exp memory) {
        return Exp({mantissa: div_Uint(a.mantissa, b)});
    }

    function div_UintExp(uint a, Exp memory b) internal pure returns (uint) {
        return div_Uint(mul_Uint(a, expScale), b.mantissa);
    }

    function div_Double(
        Double memory a,
        Double memory b
    ) internal pure returns (Double memory) {
        return
            Double({mantissa: div_Uint(mul_Uint(a.mantissa, doubleScale), b.mantissa)});
    }

    function div_DoubleUint(
        Double memory a,
        uint b
    ) internal pure returns (Double memory) {
        return Double({mantissa: div_Uint(a.mantissa, b)});
    }

    function div_UintDouble(uint a, Double memory b) internal pure returns (uint) {
        return div_Uint(mul_Uint(a, doubleScale), b.mantissa);
    }

    function div_Uint(uint a, uint b) internal pure returns (uint) {
        return div_Uint(a, b, "divide by zero");
    }

    function div_Uint(
        uint a,
        uint b,
        string memory errorMessage
    ) internal pure returns (uint) {
        require(b > 0, errorMessage);
        return a / b;
    }

    function fraction(uint a, uint b) internal pure returns (Double memory) {
        return Double({mantissa: div_Uint(mul_Uint(a, doubleScale), b)});
    }

    function mul_(Exp memory a, uint b) internal pure returns (Exp memory) {
        return Exp({mantissa: mul_Uint(a.mantissa, b)});
    }

    function add_(uint a, uint b) internal pure returns (uint) {
        return add_Uint(a, b);
    }
}