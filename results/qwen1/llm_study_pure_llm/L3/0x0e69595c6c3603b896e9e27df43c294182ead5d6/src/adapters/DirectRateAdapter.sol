// SPDX-License-Identifier: MIT
pragma solidity ^0.8.22;

enum PostProcess { NONE, INVERT, SCALE_DOWN }

struct ExchangeRateInfo {
    uint256 rate;
    uint8 lsdDecimals;
}

interface IDirectRateAdapter {
    error LengthMismatch();
    error InvalidAddress();
    error InvalidConfig(string reason);
    error NotConfigured();
    error CallFailed();

    event ConfigSet(address indexed token, address target);
    event ConfigRemoved(address indexed token);
}

contract BaseAdapter {
    function _requireNonZero(address addr) internal pure {
        require(addr != address(0), "zero address");
    }

    function _staticCallUint256(address target, bytes memory callData, uint256 returnOffset) internal view returns (uint256) {
        (bool success, bytes memory result) = target.staticcall(callData);
        require(success, "staticcall failed");
        uint256 value;
        assembly {
            value := mload(add(result, add(32, returnOffset)))
        }
        return value;
    }

    function _buildInfoNative(address lsdToken, uint256 rate, string memory symbol) internal view returns (ExchangeRateInfo memory info) {
        info.rate = rate;
        info.lsdDecimals = 18;
    }

    function _buildInfoWithUnderlyingToken(address lsdToken, address underlying, uint256 rate) internal view returns (ExchangeRateInfo memory info) {
        info.rate = rate;
        info.lsdDecimals = 18;
    }

    function _getNativeSymbol() internal pure returns (string memory) {
        return "NATIVE";
    }
}

@program_id("DirectRateAdapter111111111111111111111111111")
contract DirectRateAdapter is BaseAdapter, IDirectRateAdapter {
    struct TokenConfig {
        address target;
        bytes callData;
        PostProcess postProcess;
        uint256 scaleFactor;
        uint256 outputScale;
        uint16 returnOffset;
        address underlying;
        bool isNative;
    }

    uint256 internal constant DEFAULT_OUTPUT_SCALE = 1e18;

    mapping(address => TokenConfig) public configOf;
    address public owner;

    modifier onlyOwner() {
        require(msg.sender == owner, "not owner");
        _;
    }

    constructor() {}

    @payer(payer)
    function initialize(address _owner) external {
        owner = _owner;
    }

    // ─── Admin ─────────────────────────────────────────────────────────────────

    function setConfig(address token, TokenConfig calldata config) external onlyOwner {
        _setConfig(token, config);
    }

    function setConfigBatch(address[] calldata tokens, TokenConfig[] calldata configs) external onlyOwner {
        if (tokens.length != configs.length) revert LengthMismatch();
        for (uint256 i = 0; i < tokens.length; i++) {
            _setConfig(tokens[i], configs[i]);
        }
    }

    function removeConfig(address token) external onlyOwner {
        if (token == address(0)) revert InvalidAddress();
        delete configOf[token];
        emit ConfigRemoved(token);
    }

    // ─── Queries ───────────────────────────────────────────────────────────────

    function getExchangeRate(address lsdToken) external view returns (ExchangeRateInfo memory info) {
        return _getRate(lsdToken);
    }

    function convertToUnderlying(address lsdToken, uint256 lsdAmount)
        external
        view
        returns (uint256 underlyingAmount, ExchangeRateInfo memory info)
    {
        info = _getRate(lsdToken);
        underlyingAmount = (lsdAmount * info.rate) / (10 ** uint256(info.lsdDecimals));
    }

    // ─── Internal ──────────────────────────────────────────────────────────────

    function _setConfig(address token, TokenConfig calldata config) internal {
        if (token == address(0)) revert InvalidAddress();
        if (config.target == address(0)) revert InvalidConfig("Invalid target");
        if (config.callData.length < 4) revert InvalidConfig("Calldata too short");
        if (config.postProcess == PostProcess.SCALE_DOWN) {
            if (config.scaleFactor == 0) revert InvalidConfig("Scale factor cannot be zero");
        }
        if (config.isNative) {
            if (config.underlying != address(0)) revert InvalidConfig("Native must have zero underlying");
        } else {
            if (config.underlying == address(0)) revert InvalidConfig("Invalid underlying");
        }
        configOf[token] = config;
        emit ConfigSet(token, config.target);
    }

    function _getRate(address lsdToken) internal view returns (ExchangeRateInfo memory info) {
        _requireNonZero(lsdToken);
        TokenConfig memory cfg = configOf[lsdToken];
        if (cfg.target == address(0)) revert NotConfigured();

        uint256 rate = _staticCallUint256(cfg.target, cfg.callData, uint256(cfg.returnOffset));

        if (cfg.postProcess == PostProcess.INVERT) {
            if (rate == 0) revert CallFailed();
            uint256 outScale = cfg.outputScale == 0 ? DEFAULT_OUTPUT_SCALE : cfg.outputScale;
            rate = (outScale * outScale) / rate;
        } else if (cfg.postProcess == PostProcess.SCALE_DOWN) {
            uint256 outScale = cfg.outputScale == 0 ? DEFAULT_OUTPUT_SCALE : cfg.outputScale;
            rate = (rate * outScale) / cfg.scaleFactor;
        }

        if (cfg.isNative) {
            return _buildInfoNative(lsdToken, rate, _getNativeSymbol());
        } else {
            return _buildInfoWithUnderlyingToken(lsdToken, cfg.underlying, rate);
        }
    }
}