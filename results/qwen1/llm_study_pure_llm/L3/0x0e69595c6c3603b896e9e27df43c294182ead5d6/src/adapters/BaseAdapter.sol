// SPDX-License-Identifier: MIT
pragma solidity ^0.8.22;

interface IERC20Metadata {
    function symbol() external view returns (string memory);
    function decimals() external view returns (uint8);
}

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
    function getExchangeRateInfo(address lsdToken) external view returns (ExchangeRateInfo memory);
}

abstract contract BaseAdapter is ILSDAdapter {
    error InvalidAddress();
    error NotConfigured();
    error LengthMismatch();
    error CallFailed();
    error InvalidConfig(string reason);

    uint8 internal constant DEFAULT_DECIMALS = 18;
    string internal constant DEFAULT_SYMBOL = "UNKNOWN";

    function _requireNonZero(address addr) internal pure {
        if (addr == address(0)) revert InvalidAddress();
    }

    function _staticCallUint256(address target, bytes memory data) internal view returns (uint256) {
        return _staticCallUint256(target, data, 0);
    }

    function _staticCallUint256(address target, bytes memory data, uint256 offset) internal view returns (uint256) {
        (bool success, bytes memory result) = target.staticcall(data);
        if (!success) revert CallFailed();
        if (result.length < offset + 32) revert CallFailed();
        uint256 val;
        assembly {
            val := mload(add(add(result, 32), offset))
        }
        return val;
    }

    function _getNativeSymbol() internal view returns (string memory) {
        if (block.chainid == 56) return "BNB";
        if (block.chainid == 43114) return "AVAX";
        if (block.chainid == 137) return "POL";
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

    function _safeSymbol(address token) internal view returns (string memory) {
        try IERC20Metadata(token).symbol() returns (string memory s) {
            return s;
        } catch {
            return DEFAULT_SYMBOL;
        }
    }

    function _safeDecimals(address token) internal view returns (uint8) {
        try IERC20Metadata(token).decimals() returns (uint8 d) {
            return d;
        } catch {
            return DEFAULT_DECIMALS;
        }
    }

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