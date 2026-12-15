// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.13;

import {CurveFactoryRequest, Dex} from "../../types/request.sol";
import {CurveStableResponseV3, CurveCryptoResponseV2} from "../../types/response.sol";
import {ERC20} from "openzeppelin-contracts/contracts/token/ERC20/ERC20.sol";
import {CurveStablePool} from "../../abis/curve_stable_pool.sol";
import {CurveStableFactory} from "../../abis/curve_stable_factory.sol";
import {CurveMetaRegistry} from "../../abis/curve_meta_registry.sol";
import {CurveCryptoPool} from "../../abis/curve_crypto_pool.sol";
import {CurvePoolLib} from "./CurvePoolLib.sol";

/// @dev Curve 稳定池详情 + curveCryptoPoolInfoV2
library CurveFactoryLib {
    function curveStablePoolInfoNgByMeta(CurveFactoryRequest calldata params)
        private
        view
        returns (CurveStableResponseV3 memory response)
    {
        address poolAddr = params.pool;
        address metaRegistryAddr = params.metaRegistry;
        bool isMetaPool = CurveMetaRegistry.is_meta(metaRegistryAddr, poolAddr);
        uint256 nCoins = CurveMetaRegistry.get_n_coins(metaRegistryAddr, poolAddr);
        address[8] memory coins = CurveMetaRegistry.get_coins(metaRegistryAddr, poolAddr);
        uint256[8] memory balances = CurveMetaRegistry.get_balances(metaRegistryAddr, poolAddr);
        uint256[] memory rates = CurveStablePool.stored_rates(poolAddr);

        response.tokens = new address[](nCoins);
        response.balances = new uint256[](nCoins);
        response.names = new string[](nCoins);
        response.symbols = new string[](nCoins);
        response.decimals = new uint256[](nCoins);
        response.assetTypes = new uint256[](nCoins);
        response.storeRates = new uint256[](nCoins);

        for (uint256 i = 0; i < nCoins; i++) {
            address token = coins[i];
            response.tokens[i] = token;
            response.balances[i] = balances[i];
            response.storeRates[i] = rates[i];
            if (token != CurvePoolLib.NATIVE_TOKEN) {
                (response.decimals[i], response.names[i], response.symbols[i]) =
                    CurvePoolLib.getNonNativeTokenInfo(token);
            } else {
                response.tokens[i] = address(0);
                response.decimals[i] = 18;
                response.names[i] = "Ether";
                response.symbols[i] = "ETH";
            }
        }

        if (isMetaPool) {
            address lpToken = CurveMetaRegistry.get_lp_token(metaRegistryAddr, poolAddr);
            address baseAddr = CurveMetaRegistry.get_base_pool(metaRegistryAddr, poolAddr);
            response.metaPool.basePoolAddr = baseAddr;

            uint256 baseN = CurveMetaRegistry.get_n_coins(metaRegistryAddr, baseAddr);
            response.metaPool.nCoins = baseN;

            address[8] memory baseCoins = CurveMetaRegistry.get_coins(metaRegistryAddr, baseAddr);
            uint256[8] memory baseBalances = CurveMetaRegistry.get_balances(metaRegistryAddr, baseAddr);

            response.metaPool.ng = false;
            (bool dmaSuccess, bytes memory dmaResult) = baseAddr.staticcall(abi.encodeWithSignature("D_ma_time()"));
            if (dmaSuccess && dmaResult.length >= 32) {
                response.metaPool.ng = true;
            }

            response.metaPool.balances = new uint256[](baseN);
            response.metaPool.decimals = new uint256[](baseN);
            response.metaPool.StoredRates = new uint256[](baseN);
            response.metaPool.tokens = new address[](baseN);
            response.metaPool.names = new string[](baseN);
            response.metaPool.symbols = new string[](baseN);

            for (uint256 i = 0; i < baseN; i++) {
                address token = baseCoins[i];
                response.metaPool.balances[i] = baseBalances[i];
                response.metaPool.tokens[i] = token;

                if (token != CurvePoolLib.NATIVE_TOKEN) {
                    (response.metaPool.decimals[i], response.metaPool.names[i], response.metaPool.symbols[i]) =
                        CurvePoolLib.getNonNativeTokenInfo(token);
                } else {
                    response.metaPool.decimals[i] = 18;
                    response.metaPool.names[i] = "Ether";
                    response.metaPool.symbols[i] = "ETH";
                    response.metaPool.tokens[i] = address(0);
                }
            }

            response.metaPool.lpToken = lpToken;
            response.metaPool.fee = CurveStablePool.fee(baseAddr);
            response.metaPool.totalSupply = ERC20(lpToken).totalSupply();

            (bool futureATimeSuccess, bytes memory futureATimeResult) = baseAddr.staticcall(abi.encodeWithSignature("future_A_time()"));
            if (futureATimeSuccess && futureATimeResult.length >= 32) {
                response.metaPool.futureATime = abi.decode(futureATimeResult, (uint256));
            } else {
                response.metaPool.futureATime = 0;
            }

            (bool futureASuccess, bytes memory futureAResult) = baseAddr.staticcall(abi.encodeWithSignature("future_A()"));
            if (futureASuccess && futureAResult.length >= 32) {
                response.metaPool.futureA = abi.decode(futureAResult, (uint256));
            } else {
                response.metaPool.futureA = 0;
            }

            (bool initialATimeSuccess, bytes memory initialATimeResult) = baseAddr.staticcall(abi.encodeWithSignature("initial_A_time()"));
            if (initialATimeSuccess && initialATimeResult.length >= 32) {
                response.metaPool.initialATime = abi.decode(initialATimeResult, (uint256));
            } else {
                response.metaPool.initialATime = 0;
            }

            (bool initialASuccess, bytes memory initialAResult) = baseAddr.staticcall(abi.encodeWithSignature("initial_A()"));
            if (initialASuccess && initialAResult.length >= 32) {
                response.metaPool.initialA = abi.decode(initialAResult, (uint256));
            } else {
                response.metaPool.initialA = 0;
            }

            if (response.metaPool.ng) {
                response.metaPool.StoredRates = CurveStablePool.stored_rates(baseAddr);
                response.metaPool.OffPegFeeMultiplier = CurveStablePool.offpeg_fee_multiplier(baseAddr);
            }
        } else {
            address[10] memory handle = CurveMetaRegistry.get_registry_handlers_from_pool(metaRegistryAddr, poolAddr);
            address poolFactory = CurveMetaRegistry.get_base_registry(metaRegistryAddr, handle[0]);
            response.assetTypes = CurveStableFactory.get_pool_asset_types(poolFactory, poolAddr);

            response.metaPool.balances = new uint256[](0);
            response.metaPool.decimals = new uint256[](0);
            response.metaPool.tokens = new address[](0);
            response.metaPool.names = new string[](0);
            response.metaPool.symbols = new string[](0);
            response.metaPool.StoredRates = new uint256[](0);
        }
        response.blockNumber = block.number;
        response.isMeta = isMetaPool;
        response.nCoins = nCoins;
        response.fee = CurveStablePool.fee(poolAddr);
        response.adminFee = CurveStablePool.admin_fee(poolAddr);
        response.offPegFeeMultiplier = CurveStablePool.offpeg_fee_multiplier(poolAddr);

        (bool futureATimeSuccess, bytes memory futureATimeResult) = poolAddr.staticcall(abi.encodeWithSignature("future_A_time()"));
        if (futureATimeSuccess && futureATimeResult.length >= 32) {
            response.futureATime = abi.decode(futureATimeResult, (uint256));
        } else {
            response.futureATime = 0;
        }

        (bool futureASuccess, bytes memory futureAResult) = poolAddr.staticcall(abi.encodeWithSignature("future_A()"));
        if (futureASuccess && futureAResult.length >= 32) {
            response.futureA = abi.decode(futureAResult, (uint256));
        } else {
            response.futureA = 0;
        }

        (bool initialATimeSuccess, bytes memory initialATimeResult) = poolAddr.staticcall(abi.encodeWithSignature("initial_A_time()"));
        if (initialATimeSuccess && initialATimeResult.length >= 32) {
            response.initialATime = abi.decode(initialATimeResult, (uint256));
        } else {
            response.initialATime = 0;
        }

        (bool initialASuccess, bytes memory initialAResult) = poolAddr.staticcall(abi.encodeWithSignature("initial_A()"));
        if (initialASuccess && initialAResult.length >= 32) {
            response.initialA = abi.decode(initialAResult, (uint256));
        } else {
            response.initialA = 0;
        }

        return response;
    }

    function curveStablePoolInfoV1ByMeta(CurveFactoryRequest calldata params)
        private
        view
        returns (CurveStableResponseV3 memory response)
    {
        address poolAddr = params.pool;
        address metaRegistryAddr = params.metaRegistry;
        response.blockNumber = block.number;
        bool isMetaPool = CurveMetaRegistry.is_meta(metaRegistryAddr, poolAddr);
        response.isMeta = isMetaPool;
        uint256 nCoin = CurveMetaRegistry.get_n_coins(metaRegistryAddr, poolAddr);
        response.nCoins = nCoin;

        response.tokens = new address[](nCoin);
        response.balances = new uint256[](nCoin);
        response.names = new string[](nCoin);
        response.symbols = new string[](nCoin);
        response.decimals = new uint256[](nCoin);
        response.assetTypes = new uint256[](nCoin);
        response.storeRates = new uint256[](nCoin);
        address[8] memory coins = CurveMetaRegistry.get_coins(metaRegistryAddr, poolAddr);
        uint256[8] memory balances = CurveMetaRegistry.get_balances(metaRegistryAddr, poolAddr);

        for (uint256 i = 0; i < nCoin; i++) {
            address token = coins[i];
            response.balances[i] = balances[i];
            if (token != CurvePoolLib.NATIVE_TOKEN) {
                response.tokens[i] = token;
                (response.decimals[i], response.names[i], response.symbols[i]) =
                    CurvePoolLib.getNonNativeTokenInfo(token);
            } else {
                response.decimals[i] = 18;
                response.names[i] = "Ether";
                response.symbols[i] = "ETH";
                response.tokens[i] = address(0);
            }
        }

        bytes memory callData = abi.encodeWithSignature("stored_rates()");
        (bool success, bytes memory result) = poolAddr.staticcall(callData);

        if (success && result.length >= 32) {
            CurvePoolLib.fillStoreRatesFromBytes(result, nCoin, response.storeRates);
        } else {
            for (uint256 i = 0; i < nCoin; i++) {
                if (response.decimals[i] <= 36) {
                    response.storeRates[i] = 10 ** (36 - response.decimals[i]);
                } else {
                    response.storeRates[i] = 1;
                }
            }
        }

        if (isMetaPool) {
            address lpToken = CurveMetaRegistry.get_lp_token(metaRegistryAddr, poolAddr);
            address baseAddr = CurveMetaRegistry.get_base_pool(metaRegistryAddr, poolAddr);
            response.metaPool.basePoolAddr = baseAddr;
            uint256 baseN = CurveMetaRegistry.get_n_coins(metaRegistryAddr, baseAddr);
            uint256[8] memory baseBalances = CurveMetaRegistry.get_balances(metaRegistryAddr, baseAddr);
            address[8] memory baseCoins = CurveMetaRegistry.get_coins(metaRegistryAddr, baseAddr);
            response.metaPool.balances = new uint256[](baseN);
            response.metaPool.decimals = new uint256[](baseN);
            response.metaPool.tokens = new address[](baseN);
            response.metaPool.names = new string[](baseN);
            response.metaPool.symbols = new string[](baseN);

            for (uint256 i = 0; i < baseN; i++) {
                address token = baseCoins[i];
                response.metaPool.balances[i] = baseBalances[i];
                response.metaPool.tokens[i] = token;

                if (token != CurvePoolLib.NATIVE_TOKEN) {
                    (response.metaPool.decimals[i], response.metaPool.names[i], response.metaPool.symbols[i]) =
                        CurvePoolLib.getNonNativeTokenInfo(token);
                } else {
                    response.metaPool.decimals[i] = 18;
                    response.metaPool.names[i] = "Ether";
                    response.metaPool.symbols[i] = "ETH";
                    response.metaPool.tokens[i] = address(0);
                }
            }
            response.metaPool.nCoins = baseN;
            response.metaPool.lpToken = lpToken;
            response.metaPool.fee = CurveStablePool.fee(baseAddr);
            response.metaPool.totalSupply = ERC20(lpToken).totalSupply();

            (bool futureATimeSuccess, bytes memory futureATimeResult) = baseAddr.staticcall(abi.encodeWithSignature("future_A_time()"));
            if (futureATimeSuccess && futureATimeResult.length >= 32) {
                response.metaPool.futureATime = abi.decode(futureATimeResult, (uint256));
            } else {
                response.metaPool.futureATime = 0;
            }

            (bool futureASuccess, bytes memory futureAResult) = baseAddr.staticcall(abi.encodeWithSignature("future_A()"));
            if (futureASuccess && futureAResult.length >= 32) {
                response.metaPool.futureA = abi.decode(futureAResult, (uint256));
            } else {
                response.metaPool.futureA = 0;
            }

            (bool initialATimeSuccess, bytes memory initialATimeResult) = baseAddr.staticcall(abi.encodeWithSignature("initial_A_time()"));
            if (initialATimeSuccess && initialATimeResult.length >= 32) {
                response.metaPool.initialATime = abi.decode(initialATimeResult, (uint256));
            } else {
                response.metaPool.initialATime = 0;
            }

            (bool initialASuccess, bytes memory initialAResult) = baseAddr.staticcall(abi.encodeWithSignature("initial_A()"));
            if (initialASuccess && initialAResult.length >= 32) {
                response.metaPool.initialA = abi.decode(initialAResult, (uint256));
            } else {
                response.metaPool.initialA = 0;
            }
        } else {
            response.metaPool.balances = new uint256[](0);
            response.metaPool.decimals = new uint256[](0);
            response.metaPool.tokens = new address[](0);
            response.metaPool.names = new string[](0);
            response.metaPool.symbols = new string[](0);
            response.metaPool.StoredRates = new uint256[](0);
        }

        response.fee = CurveStablePool.fee(poolAddr);
        response.adminFee = CurveStablePool.admin_fee(poolAddr);

        (bool offPegSuccess, bytes memory offPegResult) = poolAddr.staticcall(abi.encodeWithSignature("offpeg_fee_multiplier()"));
        if (offPegSuccess && offPegResult.length >= 32) {
            response.offPegFeeMultiplier = abi.decode(offPegResult, (uint256));
        } else {
            response.offPegFeeMultiplier = 0;
        }

        (bool futureATimeSuccess, bytes memory futureATimeResult) = poolAddr.staticcall(abi.encodeWithSignature("future_A_time()"));
        if (futureATimeSuccess && futureATimeResult.length >= 32) {
            response.futureATime = abi.decode(futureATimeResult, (uint256));
        } else {
            response.futureATime = 0;
        }

        (bool futureASuccess, bytes memory futureAResult) = poolAddr.staticcall(abi.encodeWithSignature("future_A()"));
        if (futureASuccess && futureAResult.length >= 32) {
            response.futureA = abi.decode(futureAResult, (uint256));
        } else {
            response.futureA = 0;
        }

        (bool initialATimeSuccess, bytes memory initialATimeResult) = poolAddr.staticcall(abi.encodeWithSignature("initial_A_time()"));
        if (initialATimeSuccess && initialATimeResult.length >= 32) {
            response.initialATime = abi.decode(initialATimeResult, (uint256));
        } else {
            response.initialATime = 0;
        }

        (bool initialASuccess, bytes memory initialAResult) = poolAddr.staticcall(abi.encodeWithSignature("initial_A()"));
        if (initialASuccess && initialAResult.length >= 32) {
            response.initialA = abi.decode(initialAResult, (uint256));
        } else {
            response.initialA = 0;
        }

        return response;
    }

    function curveStablePoolInfoV3(CurveFactoryRequest calldata params)
        internal
        view
        returns (CurveStableResponseV3 memory response)
    {
        if (params.dex == Dex.CURVE_STABLE_NG) {
            response = curveStablePoolInfoNgByMeta(params);
        } else {
            response = curveStablePoolInfoV1ByMeta(params);
        }
        address poolAddr = params.pool;
        response.aPrecision = 1;
        (bool aPreciseSuccess, bytes memory aPreciseResult) = poolAddr.staticcall(abi.encodeWithSignature("A_precise()"));
        if (aPreciseSuccess && aPreciseResult.length >= 32) {
            uint256 aPrecise = abi.decode(aPreciseResult, (uint256));
            (bool aSuccess, bytes memory aResult) = poolAddr.staticcall(abi.encodeWithSignature("A()"));
            if (aSuccess && aResult.length >= 32) {
                uint256 a = abi.decode(aResult, (uint256));
                if (a > 0) {
                    response.aPrecision = aPrecise / a;
                }
            }
        }

        uint256 nCoins = response.nCoins;
        response.actualBalances = new uint256[](nCoins);
        for (uint256 i = 0; i < nCoins; i++) {
            address token = response.tokens[i];
            if (token != address(0) && token != CurvePoolLib.NATIVE_TOKEN) {
                response.actualBalances[i] = ERC20(token).balanceOf(poolAddr);
            } else {
                response.actualBalances[i] = 0;
            }
        }

        return response;
    }

    function curveCryptoPoolInfoV2(CurveFactoryRequest calldata params)
        internal
        view
        returns (CurveCryptoResponseV2 memory response)
    {
        address poolAddr = params.pool;
        address metaRegistryAddr = params.metaRegistry;
        uint256 nCoins = CurveMetaRegistry.get_n_coins(metaRegistryAddr, poolAddr);
        address[8] memory tempTokens = CurveMetaRegistry.get_coins(metaRegistryAddr, poolAddr);
        uint256[8] memory balances = CurveMetaRegistry.get_balances(metaRegistryAddr, poolAddr);

        response.nCoins = nCoins;
        response.blockNumber = block.number;

        response.tokens = new address[](nCoins);
        response.decimals = new uint256[](nCoins);
        response.balances = new uint256[](nCoins);
        response.names = new string[](nCoins);
        response.symbols = new string[](nCoins);

        for (uint256 i = 0; i < nCoins; i++) {
            response.tokens[i] = tempTokens[i];
            response.balances[i] = balances[i];
            if (tempTokens[i] != CurvePoolLib.NATIVE_TOKEN) {
                (response.decimals[i], response.names[i], response.symbols[i]) =
                    CurvePoolLib.getNonNativeTokenInfo(tempTokens[i]);
            } else {
                response.decimals[i] = 18;
                response.names[i] = "Ether";
                response.symbols[i] = "ETH";
                response.tokens[i] = address(0);
            }
        }

        response.initialAGamma = CurveCryptoPool.initial_A_gamma(poolAddr);
        response.futureAGamma = CurveCryptoPool.future_A_gamma(poolAddr);
        response.initialAGammaTime = CurveCryptoPool.initial_A_gamma_time(poolAddr);
        response.futureAGammaTime = CurveCryptoPool.future_A_gamma_time(poolAddr);

        response.priceScales = new uint256[](nCoins - 1);
        if (nCoins == 2) {
            response.priceScales[0] = CurveCryptoPool.price_scale(poolAddr);
        } else {
            for (uint256 i = 0; i < nCoins - 1; i++) {
                response.priceScales[i] = CurveCryptoPool.price_scale(poolAddr, i);
            }
        }

        response.D = CurveCryptoPool.D(poolAddr);
        response.feeGamma = CurveCryptoPool.fee_gamma(poolAddr);
        response.midFee = CurveCryptoPool.mid_fee(poolAddr);
        response.outFee = CurveCryptoPool.out_fee(poolAddr);

        response.isKilled = false;
        if (params.dex == Dex.CURVE_CRYPTO) {
            (bool success, bytes memory data) = poolAddr.staticcall(abi.encodeWithSignature("is_killed()"));
            if (success && data.length == 32) {
                response.isKilled = abi.decode(data, (bool));
            }
        }

        response.actualBalances = new uint256[](nCoins);
        for (uint256 i = 0; i < nCoins; i++) {
            address token = response.tokens[i];
            if (token != address(0) && token != CurvePoolLib.NATIVE_TOKEN) {
                response.actualBalances[i] = ERC20(token).balanceOf(poolAddr);
            } else {
                response.actualBalances[i] = 0;
            }
        }

        response.isStableMath = false;
        if (nCoins == 2) {
            (bool mathSuccess, bytes memory mathData) = poolAddr.staticcall(abi.encodeWithSignature("MATH()"));
            if (mathSuccess && mathData.length == 32) {
                address mathAddr = abi.decode(mathData, (address));
                if (mathAddr != address(0)) {
                    bytes memory probeInput = abi.encodeWithSelector(
                        bytes4(0x29fcfcf2),
                        uint256(400000),
                        uint256(1e14),
                        uint256(1e18),
                        uint256(1e18),
                        uint256(2e18),
                        uint256(0)
                    );
                    (bool newtonSuccess,) = mathAddr.staticcall(probeInput);
                    response.isStableMath = !newtonSuccess;
                }
            }
        }

        return response;
    }
}