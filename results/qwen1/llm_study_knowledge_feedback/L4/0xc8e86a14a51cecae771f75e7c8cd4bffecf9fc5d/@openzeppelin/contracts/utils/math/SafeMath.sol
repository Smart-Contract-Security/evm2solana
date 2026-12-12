// SPDX-License-Identifier: MIT
// OpenZeppelin Contracts (last updated v4.9.0) (utils/math/SafeMath.sol)

library SafeMath {
    function tryAdd(uint64 a, uint64 b) internal pure returns (bool, uint64) {
        unchecked {
            uint64 c = a + b;
            if (c < a) return (false, 0);
            return (true, c);
        }
    }

    function trySub(uint64 a, uint64 b) internal pure returns (bool, uint64) {
        unchecked {
            if (b > a) return (false, 0);
            return (true, a - b);
        }
    }

    function tryMul(uint64 a, uint64 b) internal pure returns (bool, uint64) {
        unchecked {
            if (a == 0) return (true, 0);
            uint64 c = a * b;
            if (c / a != b) return (false, 0);
            return (true, c);
        }
    }

    function tryDiv(uint64 a, uint64 b) internal pure returns (bool, uint64) {
        unchecked {
            if (b == 0) return (false, 0);
            return (true, a / b);
        }
    }

    function tryMod(uint64 a, uint64 b) internal pure returns (bool, uint64) {
        unchecked {
            if (b == 0) return (false, 0);
            return (true, a % b);
        }
    }

    function add(uint64 a, uint64 b) internal pure returns (uint64) {
        return a + b;
    }

    function sub(uint64 a, uint64 b) internal pure returns (uint64) {
        return a - b;
    }

    function mul(uint64 a, uint64 b) internal pure returns (uint64) {
        return a * b;
    }

    function div(uint64 a, uint64 b) internal pure returns (uint64) {
        return a / b;
    }

    function mod(uint64 a, uint64 b) internal pure returns (uint64) {
        return a % b;
    }

    function sub(uint64 a, uint64 b, string memory errorMessage) internal pure returns (uint64) {
        unchecked {
            require(b <= a, errorMessage);
            return a - b;
        }
    }

    function div(uint64 a, uint64 b, string memory errorMessage) internal pure returns (uint64) {
        unchecked {
            require(b > 0, errorMessage);
            return a / b;
        }
    }

    function mod(uint64 a, uint64 b, string memory errorMessage) internal pure returns (uint64) {
        unchecked {
            require(b > 0, errorMessage);
            return a % b;
        }
    }
}