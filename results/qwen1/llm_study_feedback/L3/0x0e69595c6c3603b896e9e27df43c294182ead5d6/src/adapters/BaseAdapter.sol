// SPDX-License-Identifier: MIT
pragma solidity ^0.8.22;

struct ExchangeRateInfo {
    address lsdToken;
    string lsdSymbol;
    uint8 lsdDecimals;
    address underlyingAsset;
    string underlyingSymbol;
    uint8 underlyingDecimals;
    bool isNative;
    uint256 rate;
    uint256 timestamp;
}

interface ILSDAdapter {
}

interface IERC20Metadata {
    function symbol() external view returns (string memory);
    function decimals() external view returns (uint8);
}

/// @title BaseAdapter
/// @notice Common helpers for LSD adapters
abstract contract BaseAdapter is ILSDAdapter {
    /// @dev Default decimals fallback when token does not implement decimals()
    uint8 internal constant DEFAULT_DECIMALS = 18;
    /// @dev Default symbol fallback when token does not implement symbol()
    string internal constant DEFAULT_SYMBOL = "UNKNOWN";

    function _requireNonZero(address addr) internal pure {
        require(addr != address(0), "InvalidAddress");
    }

    function _staticCallUint256(address target, bytes memory data) internal view returns (uint256) {
        return _staticCallUint256(target, data, 0);
    }

    function _staticCallUint256(address target, bytes memory data, uint256 offset) internal view returns (uint256) {
        (bool success, bytes memory result) = target.call(data);
        require(success, "CallFailed");
        require(result.length >= offset + 32, "CallFailed");
        uint256 val;
        assembly {
            val := mload(add(add(result, 32), offset))
        }
        return val;
    }

    function _getNativeSymbol() internal pure returns (string memory) {
        // Solana does not have block.chainid; default to ETH
        return "ETH";
    }

    function _buildInfoWithUnderlyingToken(address lsdToken, address underlyingToken, uint256 rate)
        internal
        view
        returns (ExchangeRateInfo memory info)
    {
        return _buildInfo(lsdToken, underlyingToken, false, rate, "");
    }

    function _buildInfoNative(address lsdToken, uint256 rate, string memory nativeSymbol)
        internal
        view
        returns (ExchangeRateInfo memory info)
    {
        return _buildInfo(lsdToken, address(0), true, rate, nativeSymbol);
    }

    /// @notice Build ExchangeRateInfo with hardcoded lsdSymbol (for tokens with problematic symbol())
    function _buildInfoNativeWithSymbol(
        address lsdToken,
        string memory lsdSymbol,
        uint256 rate,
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
            timestamp: block.timestamp
        });
    }

    /// @notice Build ExchangeRateInfo with hardcoded symbols (for tokens with problematic symbol())
    function _buildInfoWithSymbols(
        address lsdToken,
        string memory lsdSymbol,
        address underlyingToken,
        string memory underlyingSymbol,
        uint256 rate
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
            timestamp: block.timestamp
        });
    }

    function _buildInfo(
        address lsdToken,
        address underlyingToken,
        bool isNative,
        uint256 rate,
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
            timestamp: block.timestamp
        });
    }

    /// @dev Safely fetch token symbol; falls back to "UNKNOWN" if call reverts.
    function _safeSymbol(address token) internal view returns (string memory) {
        if (token == address(0)) {
            return DEFAULT_SYMBOL;
        }
        IERC20Metadata iface = IERC20Metadata(token);
        (bool success, bytes memory result) = address(iface).call(abi.encodeWithSelector(iface.symbol.selector));
        if (success && result.length >= 32) {
            return abi.decode(result, (string));
        }
        return DEFAULT_SYMBOL;
    }

    /// @dev Safely fetch token decimals; falls back to 18 if call reverts.
    function _safeDecimals(address token) internal view returns (uint8) {
        if (token == address(0)) {
            return DEFAULT_DECIMALS;
        }
        IERC20Metadata iface = IERC20Metadata(token);
        (bool success, bytes memory result) = address(iface).call(abi.encodeWithSelector(iface.decimals.selector));
        if (success && result.length >= 32) {
            return abi.decode(result, (uint8));
        }
        return DEFAULT_DECIMALS;
    }

    /// @dev Convert bytes32 to string, stripping trailing zero bytes
    function _bytes32ToString(bytes32 b) internal pure returns (string memory) {
        uint256 len = 0;
        while (len < 32 && b[len] != 0) {
            len++;
        }
        bytes memory result = new bytes(len);
        for (uint256 i = 0; i < len; i++) {
            result[i] = b[i];
        }
        return string(result);
    }
}