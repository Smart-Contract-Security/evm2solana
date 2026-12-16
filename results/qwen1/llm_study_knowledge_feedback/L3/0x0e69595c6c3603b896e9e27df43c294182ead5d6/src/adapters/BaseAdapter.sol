import 'solana';

interface ILSDAdapter {
    struct ExchangeRateInfo {
        address lsdToken;
        string lsdSymbol;
        uint8 lsdDecimals;
        address underlyingAsset;
        string underlyingSymbol;
        uint8 underlyingDecimals;
        bool isNative;
        uint64 rate;
        uint64 timestamp;
    }
}

interface IERC20Metadata {
    function symbol() external view returns (string memory);
    function decimals() external view returns (uint8);
}

abstract contract BaseAdapter is ILSDAdapter {
    uint8 internal constant DEFAULT_DECIMALS = 18;
    string internal constant DEFAULT_SYMBOL = "UNKNOWN";

    function _requireNonZero(address addr) internal pure {
        require(addr != address(0));
    }

    function _getNativeSymbol() internal view returns (string memory) {
        return "SOL";
    }

    function _buildInfoWithUnderlyingToken(address lsdToken, address underlyingToken, uint64 rate)
        internal
        view
        returns (ExchangeRateInfo memory info)
    {
        return _buildInfo(lsdToken, underlyingToken, false, rate, "");
    }

    function _buildInfoNative(address lsdToken, uint64 rate, string memory nativeSymbol)
        internal
        view
        returns (ExchangeRateInfo memory info)
    {
        return _buildInfo(lsdToken, address(0), true, rate, nativeSymbol);
    }

    function _buildInfoNativeWithSymbol(
        address lsdToken,
        string memory lsdSymbol,
        uint64 rate,
        string memory nativeSymbol
    ) internal view returns (ExchangeRateInfo memory info) {
        uint8 lsdDecimals = _safeDecimals(lsdToken);

        info = ExchangeRateInfo({
            lsdToken: lsdToken,
            lsdSymbol: lsdSymbol,
            lsdDecimals: lsdDecimals,
            underlyingAsset: address(0),
            underlyingSymbol: nativeSymbol,
            underlyingDecimals: 18,
            isNative: true,
            rate: rate,
            timestamp: uint64(block.timestamp)
        });
    }

    function _buildInfoWithSymbols(
        address lsdToken,
        string memory lsdSymbol,
        address underlyingToken,
        string memory underlyingSymbol,
        uint64 rate
    ) internal view returns (ExchangeRateInfo memory info) {
        uint8 lsdDecimals = _safeDecimals(lsdToken);
        uint8 underlyingDecimals = _safeDecimals(underlyingToken);

        info = ExchangeRateInfo({
            lsdToken: lsdToken,
            lsdSymbol: lsdSymbol,
            lsdDecimals: lsdDecimals,
            underlyingAsset: underlyingToken,
            underlyingSymbol: underlyingSymbol,
            underlyingDecimals: underlyingDecimals,
            isNative: false,
            rate: rate,
            timestamp: uint64(block.timestamp)
        });
    }

    function _buildInfo(
        address lsdToken,
        address underlyingToken,
        bool isNative,
        uint64 rate,
        string memory nativeSymbol
    ) internal view returns (ExchangeRateInfo memory info) {
        uint8 lsdDecimals = _safeDecimals(lsdToken);
        string memory lsdSymbol = _safeSymbol(lsdToken);

        address underlyingAsset = isNative ? address(0) : underlyingToken;
        string memory underlyingSymbol;
        uint8 underlyingDecimals;

        if (isNative) {
            underlyingSymbol = nativeSymbol;
            underlyingDecimals = 18;
        } else {
            underlyingSymbol = _safeSymbol(underlyingToken);
            underlyingDecimals = _safeDecimals(underlyingToken);
        }

        info = ExchangeRateInfo({
            lsdToken: lsdToken,
            lsdSymbol: lsdSymbol,
            lsdDecimals: lsdDecimals,
            underlyingAsset: underlyingAsset,
            underlyingSymbol: underlyingSymbol,
            underlyingDecimals: underlyingDecimals,
            isNative: isNative,
            rate: rate,
            timestamp: uint64(block.timestamp)
        });
    }

    function _safeSymbol(address token) internal view returns (string memory) {
        if (token == address(0)) {
            return DEFAULT_SYMBOL;
        }
        return DEFAULT_SYMBOL;
    }

    function _safeDecimals(address token) internal view returns (uint8) {
        if (token == address(0)) {
            return DEFAULT_DECIMALS;
        }
        return DEFAULT_DECIMALS;
    }

    function _bytes32ToString(bytes32 b) internal pure returns (string memory) {
        uint64 len = 0;
        while (len < 32 && b[len] != 0) {
            len++;
        }
        bytes memory result = new bytes(len);
        for (uint64 i = 0; i < len; i++) {
            result[i] = b[i];
        }
        return string(result);
    }
}