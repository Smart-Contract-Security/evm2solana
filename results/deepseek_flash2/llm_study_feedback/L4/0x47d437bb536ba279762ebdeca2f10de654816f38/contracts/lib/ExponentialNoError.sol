// SPDX-License-Identifier: BSD-3-Clause
pragma solidity ^0.8.22;

// solhint-disable

/**
 * @title Exponential module for storing fixed-precision decimals
 * @author Compound
 * @notice Exp is a struct which stores decimals with a fixed precision of 18 decimal places.
 *         Thus, if we wanted to store the 5.1, mantissa would store 5.1e18. That is:
 *         `Exp({mantissa: 5100000000000000000})`.
 */
contract ExponentialNoError {
    uint256 constant expScale = 1e18;
    uint256 constant doubleScale = 1e36;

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
        Exp memory product = mul_(a, scalar);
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
        return Exp({mantissa: add_Uint(a.mantissa, b.mantissa)});
    }

    function add_Double(
        Double memory a,
        Double memory b
    ) internal pure returns (Double memory) {
        return Double({mantissa: add_Uint(a.mantissa, b.mantissa)});
    }

    function add_Uint(uint256 a, uint256 b) internal pure returns (uint256) {
        return a + b;
    }

    function add_(uint256 a, uint256 b) internal pure returns (uint256) {
        return a + b;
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

    function sub_Uint(uint256 a, uint256 b) internal pure returns (uint256) {
        return a - b;
    }

    function mul_ExpExp(
        Exp memory a,
        Exp memory b
    ) internal pure returns (Exp memory) {
        return Exp({mantissa: mul_Uint(a.mantissa, b.mantissa) / expScale});
    }

    function mul_ExpUint(
        Exp memory a,
        uint256 b
    ) internal pure returns (Exp memory) {
        return Exp({mantissa: mul_Uint(a.mantissa, b)});
    }

    function mul_UintExp(uint256 a, Exp memory b) internal pure returns (uint256) {
        return mul_Uint(a, b.mantissa) / expScale;
    }

    function mul_DoubleDouble(
        Double memory a,
        Double memory b
    ) internal pure returns (Double memory) {
        return Double({mantissa: mul_Uint(a.mantissa, b.mantissa) / doubleScale});
    }

    function mul_DoubleUint(
        Double memory a,
        uint256 b
    ) internal pure returns (Double memory) {
        return Double({mantissa: mul_Uint(a.mantissa, b)});
    }

    function mul_UintDouble(uint256 a, Double memory b) internal pure returns (uint256) {
        return mul_Uint(a, b.mantissa) / doubleScale;
    }

    function mul_Uint(uint256 a, uint256 b) internal pure returns (uint256) {
        return a * b;
    }

    function mul_(Exp memory a, uint256 b) internal pure returns (Exp memory) {
        return Exp({mantissa: mul_Uint(a.mantissa, b)});
    }

    function div_ExpExp(
        Exp memory a,
        Exp memory b
    ) internal pure returns (Exp memory) {
        return Exp({mantissa: div_Uint(mul_Uint(a.mantissa, expScale), b.mantissa)});
    }

    function div_ExpUint(
        Exp memory a,
        uint256 b
    ) internal pure returns (Exp memory) {
        return Exp({mantissa: div_Uint(a.mantissa, b)});
    }

    function div_UintExp(uint256 a, Exp memory b) internal pure returns (uint256) {
        return div_Uint(mul_Uint(a, expScale), b.mantissa);
    }

    function div_DoubleDouble(
        Double memory a,
        Double memory b
    ) internal pure returns (Double memory) {
        return
            Double({mantissa: div_Uint(mul_Uint(a.mantissa, doubleScale), b.mantissa)});
    }

    function div_DoubleUint(
        Double memory a,
        uint256 b
    ) internal pure returns (Double memory) {
        return Double({mantissa: div_Uint(a.mantissa, b)});
    }

    function div_UintDouble(uint256 a, Double memory b) internal pure returns (uint256) {
        return div_Uint(mul_Uint(a, doubleScale), b.mantissa);
    }

    function div_Uint(uint256 a, uint256 b) internal pure returns (uint256) {
        return a / b;
    }

    function fraction(
        uint256 a,
        uint256 b
    ) internal pure returns (Double memory) {
        return Double({mantissa: div_Uint(mul_Uint(a, doubleScale), b)});
    }
}

// solhint-enable