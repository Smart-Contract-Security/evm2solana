// SPDX-License-Identifier: MIT
pragma solidity ^0.8.22;

@program_id("DirectRateAdapter11111111111111111111111111")
contract DirectRateAdapter {
    enum PostProcess { NONE, INVERT, SCALE_DOWN }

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

    struct ExchangeRateInfo {
        address lsdToken;
        address underlying;
        uint256 rate;
        uint8 lsdDecimals;
        uint8 underlyingDecimals;
        string symbol;
    }

    event ConfigSet(address indexed token, address indexed target);
    event ConfigRemoved(address indexed token);

    uint256 internal constant DEFAULT_OUTPUT_SCALE = 1e18;

    mapping(address => TokenConfig) public configOf;
    address public owner;
    bool private _initialized;

    @payer(payer)
    constructor(address payer) {}

    function initialize(address _owner) external {
        require(!_initialized, "Already initialized");
        _initialized = true;
        owner = _owner;
    }

    modifier onlyOwner() {
        require(tx.accounts[0].key == owner, "Unauthorized");
        _;
    }

    function setConfig(address token, TokenConfig calldata config) external onlyOwner {
        _setConfig(token, config);
    }

    function setConfigBatch(address[] calldata tokens, TokenConfig[] calldata configs) external onlyOwner {
        require(tokens.length == configs.length, "LengthMismatch");
        for (uint256 i = 0; i < tokens.length; i++) {
            _setConfig(tokens[i], configs[i]);
        }
    }

    function removeConfig(address token) external onlyOwner {
        require(token != address(0), "InvalidAddress");
        delete configOf[token];
        emit ConfigRemoved(token);
    }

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

    function _setConfig(address token, TokenConfig calldata config) internal {
        require(token != address(0), "InvalidAddress");
        require(config.target != address(0), "Invalid target");
        require(config.callData.length >= 4, "Calldata too short");
        if (config.postProcess == PostProcess.SCALE_DOWN) {
            require(config.scaleFactor != 0, "Scale factor cannot be zero");
        }
        if (config.isNative) {
            require(config.underlying == address(0), "Native must have zero underlying");
        } else {
            require(config.underlying != address(0), "Invalid underlying");
        }
        configOf[token] = config;
        emit ConfigSet(token, config.target);
    }

    function _getRate(address lsdToken) internal view returns (ExchangeRateInfo memory info) {
        _requireNonZero(lsdToken);
        TokenConfig memory cfg = configOf[lsdToken];
        require(cfg.target != address(0), "NotConfigured");

        uint256 rate = _staticCallUint256(cfg.target, cfg.callData, uint256(cfg.returnOffset));

        if (cfg.postProcess == PostProcess.INVERT) {
            require(rate != 0, "CallFailed");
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
        require(addr != address(0), "ZeroAddress");
    }

    function _staticCallUint256(address target, bytes memory callData, uint256 returnOffset) internal view returns (uint256 result) {
        (bool success, bytes memory data) = target.staticcall(callData);
        require(success && data.length >= returnOffset + 32, "CallFailed");
        assembly {
            result := mload(add(data, add(32, returnOffset)))
        }
    }

    function _buildInfoNative(address lsdToken, uint256 rate, string memory symbol) internal pure returns (ExchangeRateInfo memory info) {
        info.lsdToken = lsdToken;
        info.underlying = address(0);
        info.rate = rate;
        info.lsdDecimals = 18;
        info.underlyingDecimals = 9;
        info.symbol = symbol;
    }

    function _buildInfoWithUnderlyingToken(address lsdToken, address underlying, uint256 rate) internal pure returns (ExchangeRateInfo memory info) {
        info.lsdToken = lsdToken;
        info.underlying = underlying;
        info.rate = rate;
        info.lsdDecimals = 18;
        info.underlyingDecimals = 18;
        info.symbol = "";
    }

    function _getNativeSymbol() internal pure returns (string memory) {
        return "SOL";
    }
}