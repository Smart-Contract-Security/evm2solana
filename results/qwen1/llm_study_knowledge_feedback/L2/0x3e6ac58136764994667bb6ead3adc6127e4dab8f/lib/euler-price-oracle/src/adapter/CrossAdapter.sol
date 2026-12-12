@program_id("CrossAdapterProgram1111111111111111111111111")
abstract contract BaseAdapter {
    function _getQuote(uint64 inAmount, address _base, address _quote) internal view virtual returns (uint64);
}

interface IPriceOracle {
    @account(readable)
    function getQuote(uint64 inAmount, address base, address quote) external view returns (uint64);
}

library ScaleUtils {
    function getDirectionOrRevert(address _base1, address base2, address _quote1, address quote2) internal pure returns (bool) {
        if (_base1 == base2 && _quote1 == quote2) return false;
        if (_base1 == quote2 && _quote1 == base2) return true;
        revert();
    }
}

contract CrossAdapter is BaseAdapter {
    string public constant name = "CrossAdapter";
    address public immutable base;
    address public immutable cross;
    address public immutable quote;
    address public immutable oracleBaseCross;
    address public immutable oracleCrossQuote;

    @payer(payer)
    constructor(address _base, address _cross, address _quote, address _oracleBaseCross, address _oracleCrossQuote) {
        base = _base;
        cross = _cross;
        quote = _quote;
        oracleBaseCross = _oracleBaseCross;
        oracleCrossQuote = _oracleCrossQuote;
    }

    @account(oracleCrossQuoteAccount)
    @account(oracleBaseCrossAccount)
    function _getQuote(uint64 inAmount, address _base, address _quote) internal view override returns (uint64) {
        bool inverse = ScaleUtils.getDirectionOrRevert(_base, base, _quote, quote);

        IPriceOracle oracleBC = IPriceOracle(oracleBaseCross);
        IPriceOracle oracleCQ = IPriceOracle(oracleCrossQuote);

        if (inverse) {
            inAmount = oracleCQ{accounts: [tx.accounts.oracleCrossQuoteAccount]}(oracleCrossQuote).getQuote(inAmount, quote, cross);
            return oracleBC{accounts: [tx.accounts.oracleBaseCrossAccount]}(oracleBaseCross).getQuote(inAmount, cross, base);
        } else {
            inAmount = oracleBC{accounts: [tx.accounts.oracleBaseCrossAccount]}(oracleBaseCross).getQuote(inAmount, base, cross);
            return oracleCQ{accounts: [tx.accounts.oracleCrossQuoteAccount]}(oracleCrossQuote).getQuote(inAmount, cross, quote);
        }
    }
}