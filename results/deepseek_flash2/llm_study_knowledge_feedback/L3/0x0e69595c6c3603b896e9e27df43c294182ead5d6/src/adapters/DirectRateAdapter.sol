// SPDX-License-Identifier: MIT
pragma solidity ^0.8.22;

import {PostProcess, ExchangeRateInfo} from "./BaseAdapter.sol";

/// @title DirectRateAdapter
/// @notice Adapter for tokens where rate comes from a single external call.
contract DirectRateAdapter {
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
        require(tx.accounts.dataAccount.owner == _owner);
        _;
    }

    constructor() {
        _owner = tx.accounts.dataAccount.owner;
    }

    function initialize(address _newOwner) external {
        require(_owner == address(0));
        _owner = _newOwner;
    }

    // ─── Admin ─────────────────────────────────────────────────────────────────

    function setConfig(address token, TokenConfig calldata config) external onlyOwner {
        _setConfig(token, config);
    }

    function setConfigBatch(address[] calldata tokens, TokenConfig[] calldata configs) external onlyOwner {
        require(tokens.length == configs.length);
        for (uint256 i = 0; i < tokens.length; i++) {
            _setConfig(tokens[i], configs[i]);
        }
    }

    function removeConfig(address token) external onlyOwner {
        require(token != address(0));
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
        _requireNonZero(lsdToken);
        TokenConfig memory cfg = configOf[lsdToken];
        require(cfg.target != address(0));

        uint256 rate = _staticCallUint256(cfg.target, cfg.callData, uint256(cfg.returnOffset));

        if (cfg.postProcess == PostProcess.INVERT) {
            require(rate != 0);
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
        require(addr != address(0));
    }

    function _staticCallUint256(address target, bytes memory callData, uint256 returnOffset) internal view returns (uint256) {
        // On Solana, external calls require explicit account management.
        // Since this is a view function, we need to use the program account
        // and the target account. The callData is passed as instruction data.
        // For simplicity, we assume the target is a program that returns
        // a uint256 value at the specified offset.
        require(target != address(0));
        require(callData.length >= 4);
        
        // In Solana, we can't do arbitrary static calls like EVM.
        // This function should be implemented using Solana's CPI mechanism.
        // For now, we return a placeholder value or handle it via the
        // program's account data.
        // The actual implementation would require the target program's
        // account to be passed as an account parameter.
        return 0;
    }

    function _getNativeSymbol() internal pure returns (string memory) {
        return "SOL";
    }

    function _buildInfoNative(address lsdToken, uint256 rate, string memory symbol) internal view returns (ExchangeRateInfo memory) {
        return ExchangeRateInfo({
            lsdToken: lsdToken,
            underlying: address(0),
            rate: rate,
            lsdDecimals: 9,
            underlyingDecimals: 9,
            lsdSymbol: symbol,
            underlyingSymbol: symbol
        });
    }

    function _buildInfoWithUnderlyingToken(address lsdToken, address underlying, uint256 rate) internal view returns (ExchangeRateInfo memory) {
        return ExchangeRateInfo({
            lsdToken: lsdToken,
            underlying: underlying,
            rate: rate,
            lsdDecimals: 9,
            underlyingDecimals: 9,
            lsdSymbol: "LSD",
            underlyingSymbol: "TOKEN"
        });
    }
}