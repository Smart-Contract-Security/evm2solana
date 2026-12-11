// SPDX-License-Identifier: GPL-2.0-or-later
pragma solidity ^0.8.0;

interface IERC20 {
    function decimals() external view returns (uint8);
}

interface IPriceOracle {
    function getQuote(uint256 inAmount, address base, address quote) external view returns (uint256);
    function getQuotes(uint256 inAmount, address base, address quote) external view returns (uint256, uint256);
}

library Errors {
}

abstract contract BaseAdapter is IPriceOracle {
    uint256 internal constant ADDRESS_RESERVED_RANGE = 0xffffffff;

    function getQuote(uint256 inAmount, address base, address quote) external view virtual override returns (uint256) {
        return _getQuote(inAmount, base, quote);
    }

    function getQuotes(uint256 inAmount, address base, address quote) external view virtual override returns (uint256, uint256) {
        uint256 outAmount = _getQuote(inAmount, base, quote);
        return (outAmount, outAmount);
    }

    function _getDecimals(address asset) internal view returns (uint8) {
        if (uint160(asset) <= ADDRESS_RESERVED_RANGE) return 18;
        (bool success, bytes memory data) = address(asset).staticcall(abi.encodeWithSelector(IERC20.decimals.selector));
        if (success && data.length >= 32) {
            return abi.decode(data, (uint8));
        }
        return 18;
    }

    function _getQuote(uint256, address, address) internal view virtual returns (uint256);
}