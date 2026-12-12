abstract contract BaseAdapter {
    uint64 internal constant ADDRESS_RESERVED_RANGE = 0xffffffff;

    function getQuote(uint64 inAmount, address base, address quote) external view returns (uint64) {
        return _getQuote(inAmount, base, quote);
    }

    function getQuotes(uint64 inAmount, address base, address quote) external view returns (uint64, uint64) {
        uint64 outAmount = _getQuote(inAmount, base, quote);
        return (outAmount, outAmount);
    }

    function _getDecimals(address asset) internal view returns (uint8) {
        if (uint256(uint160(asset)) <= ADDRESS_RESERVED_RANGE) return 18;
        return 18;
    }

    function _getQuote(uint64, address, address) internal view virtual returns (uint64);
}