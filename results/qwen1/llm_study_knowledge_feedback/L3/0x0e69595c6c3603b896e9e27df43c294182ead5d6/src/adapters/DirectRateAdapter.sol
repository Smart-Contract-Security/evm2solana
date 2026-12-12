contract DirectRateAdapter {
    enum PostProcess { NONE, INVERT, SCALE_DOWN }

    struct TokenConfig {
        address target;
        bytes callData;
        PostProcess postProcess;
        uint64 scaleFactor;
        uint64 outputScale;
        uint16 returnOffset;
        address underlying;
        bool isNative;
    }

    struct ExchangeRateInfo {
        uint64 rate;
        uint8 lsdDecimals;
        string symbol;
    }

    uint64 internal constant DEFAULT_OUTPUT_SCALE = 1e18;

    mapping(address => TokenConfig) public configOf;
    address public owner;

    event ConfigSet(address token, address target);
    event ConfigRemoved(address token);

    @payer(payerAccount)
    @space(512)
    constructor(@signer address payerAccount) {
        owner = payerAccount;
    }

    function initialize(address _owner) external {
        require(owner == address(0));
        owner = _owner;
    }

    modifier onlyOwner() {
        require(tx.accounts.payer.key == owner);
        _;
    }

    function setConfig(address token, TokenConfig calldata config) external onlyOwner {
        _setConfig(token, config);
    }

    function setConfigBatch(address[] calldata tokens, TokenConfig[] calldata configs) external onlyOwner {
        require(tokens.length == configs.length);
        for (uint64 i = 0; i < tokens.length; i++) {
            _setConfig(tokens[i], configs[i]);
        }
    }

    function removeConfig(address token) external onlyOwner {
        require(token != address(0));
        delete configOf[token];
        emit ConfigRemoved(token);
    }

    function getExchangeRate(address lsdToken) external view returns (ExchangeRateInfo memory info) {
        return _getRate(lsdToken);
    }

    function convertToUnderlying(address lsdToken, uint64 lsdAmount)
        external
        view
        returns (uint64 underlyingAmount, ExchangeRateInfo memory info)
    {
        info = _getRate(lsdToken);
        underlyingAmount = (lsdAmount * info.rate) / (10 ** uint64(info.lsdDecimals));
    }

    function _setConfig(address token, TokenConfig calldata config) internal {
        require(token != address(0));
        require(config.target != address(0));
        require(config.callData.length >= 4);
        if (config.postProcess == PostProcess.SCALE_DOWN) {
            require(config.scaleFactor != 0);
        }
        if (config.isNative) {
            require(config.underlying == address(0));
        } else {
            require(config.underlying != address(0));
        }
        configOf[token] = config;
        emit ConfigSet(token, config.target);
    }

    function _getRate(address lsdToken) internal view returns (ExchangeRateInfo memory info) {
        require(lsdToken != address(0));
        TokenConfig memory cfg = configOf[lsdToken];
        require(cfg.target != address(0));

        uint64 rate = 0;

        if (cfg.postProcess == PostProcess.INVERT) {
            require(rate != 0);
            uint64 outScale = cfg.outputScale == 0 ? DEFAULT_OUTPUT_SCALE : cfg.outputScale;
            rate = (outScale * outScale) / rate;
        } else if (cfg.postProcess == PostProcess.SCALE_DOWN) {
            uint64 outScale = cfg.outputScale == 0 ? DEFAULT_OUTPUT_SCALE : cfg.outputScale;
            rate = (rate * outScale) / cfg.scaleFactor;
        }

        if (cfg.isNative) {
            info.rate = rate;
            info.lsdDecimals = 9;
            info.symbol = "SOL";
        } else {
            info.rate = rate;
            info.lsdDecimals = 9;
            info.symbol = "";
        }
    }
}