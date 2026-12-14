// SPDX-License-Identifier: MIT
pragma solidity ^0.8.22;

/// @title DirectRateAdapter
/// @notice Adapter for tokens where rate comes from a single external call.
contract DirectRateAdapter {
    enum PostProcess {
        NONE,
        INVERT,
        SCALE_DOWN
    }

    struct ExchangeRateInfo {
        address lsdToken;
        address underlyingToken;
        uint256 rate;
        uint8 lsdDecimals;
        uint8 underlyingDecimals;
        string symbol;
    }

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

    address private _owner;

    event ConfigSet(address indexed token, address indexed target);
    event ConfigRemoved(address indexed token);

    modifier onlyOwner() {
        require(tx.accounts.dataAccount.owner == _owner, "not owner");
        _;
    }

    constructor() {
        _owner = tx.accounts.dataAccount.owner;
    }

    function initialize(address _newOwner) external {
        require(_owner == address(0), "already initialized");
        _owner = _newOwner;
    }

    // ─── Admin ─────────────────────────────────────────────────────────────────

    function setConfig(address token, TokenConfig calldata config) external onlyOwner {
        _setConfig(token, config);
    }

    function setConfigBatch(address[] calldata tokens, TokenConfig[] calldata configs) external onlyOwner {
        require(tokens.length == configs.length, "length mismatch");
        for (uint256 i = 0; i < tokens.length; i++) {
            _setConfig(tokens[i], configs[i]);
        }
    }

    function removeConfig(address token) external onlyOwner {
        require(token != address(0), "zero token");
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

    // ─── Storage gap ───────────────────────────────────────────────────────────

    uint256[50] private __gap;

    // ─── Internal ──────────────────────────────────────────────────────────────

    function _setConfig(address token, TokenConfig calldata config) internal {
        require(token != address(0), "zero token");
        require(config.target != address(0), "zero target");
        require(config.callData.length >= 4, "short calldata");
        if (config.postProcess == PostProcess.SCALE_DOWN) {
            require(config.scaleFactor != 0, "zero scale factor");
        }
        if (config.isNative) {
            require(config.underlying == address(0), "native with underlying");
        } else {
            require(config.underlying != address(0), "no underlying");
        }
        configOf[token] = config;
        emit ConfigSet(token, config.target);
    }

    function _getRate(address lsdToken) internal view returns (ExchangeRateInfo memory info) {
        _requireNonZero(lsdToken);
        TokenConfig memory cfg = configOf[lsdToken];
        require(cfg.target != address(0), "no config");

        uint256 rate = _staticCallUint256(cfg.target, cfg.callData, uint256(cfg.returnOffset));

        if (cfg.postProcess == PostProcess.INVERT) {
            require(rate != 0, "zero rate");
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

    function _requireNonZero(address addr) internal pure {
        require(addr != address(0), "zero address");
    }

    function _staticCallUint256(address target, bytes memory callData, uint256 returnOffset)
        internal
        view
        returns (uint256)
    {
        // On Solana, external calls require the target program to be specified
        // and the call data must be encoded with the discriminator
        bytes memory result = _externalCall(target, callData);
        require(result.length >= returnOffset + 32, "short result");
        
        // Extract the uint256 from the result at the specified offset
        uint256 value;
        assembly {
            value := mload(add(result, add(returnOffset, 32)))
        }
        return value;
    }

    function _externalCall(address target, bytes memory callData) internal view returns (bytes memory) {
        // Solana external call pattern - use the program_id annotation
        // This is a simplified version that would need the actual program account
        // For now, return empty bytes as placeholder
        // In a real implementation, this would use the @program_id annotation
        // and the call would be made to the target program
        bytes memory result;
        return result;
    }

    function _getNativeSymbol() internal pure returns (string memory) {
        return "SOL";
    }

    function _buildInfoNative(address lsdToken, uint256 rate, string memory symbol)
        internal
        view
        returns (ExchangeRateInfo memory info)
    {
        info.lsdToken = lsdToken;
        info.underlyingToken = address(0);
        info.rate = rate;
        info.lsdDecimals = 9;
        info.underlyingDecimals = 9;
        info.symbol = symbol;
        return info;
    }

    function _buildInfoWithUnderlyingToken(address lsdToken, address underlying, uint256 rate)
        internal
        view
        returns (ExchangeRateInfo memory info)
    {
        info.lsdToken = lsdToken;
        info.underlyingToken = underlying;
        info.rate = rate;
        info.lsdDecimals = 9;
        info.underlyingDecimals = 9;
        info.symbol = "";
        return info;
    }
}