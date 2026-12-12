// SPDX-License-Identifier: UNLICENSED

import {CurveFactoryRequest, Dex} from "../../types/request.sol";
import {CurveStableResponseV3, CurveCryptoResponseV2} from "../../types/response.sol";
import {CurvePoolLib} from "./CurvePoolLib.sol";

library CurveFactoryLib {
    function curveStablePoolInfoNgByMeta(CurveFactoryRequest calldata params)
        private
        view
        returns (CurveStableResponseV3 memory response)
    {
        bool isMetaPool = false;
        uint64 nCoins = 0;
        address[8] memory coins;
        uint64[8] memory balances;
        uint64[] memory rates;

        response.tokens = new address[](nCoins);
        response.balances = new uint64[](nCoins);
        response.names = new string[](nCoins);
        response.symbols = new string[](nCoins);
        response.decimals = new uint64[](nCoins);
        response.assetTypes = new uint64[](nCoins);
        response.storeRates = new uint64[](nCoins);

        for (uint64 i = 0; i < nCoins; i++) {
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
            address lpToken = address(0);
            address baseAddr = address(0);
            response.metaPool.basePoolAddr = baseAddr;

            uint64 baseN = 0;
            response.metaPool.nCoins = baseN;

            address[8] memory baseCoins;
            uint64[8] memory baseBalances;

            response.metaPool.ng = false;

            response.metaPool.balances = new uint64[](baseN);
            response.metaPool.decimals = new uint64[](baseN);
            response.metaPool.StoredRates = new uint64[](baseN);
            response.metaPool.tokens = new address[](baseN);
            response.metaPool.names = new string[](baseN);
            response.metaPool.symbols = new string[](baseN);

            for (uint64 i = 0; i < baseN; i++) {
                address token = baseCoins[i];
                response.metaPool.balances[i] = baseBalances[i];
                response.metaPool.tokens[i] = token;

                if (token != CurvePoolLib.NATIVE_TOKEN) {
                    response.metaPool.decimals[i] = 0;
                    response.metaPool.names[i] = "";
                    response.metaPool.symbols[i] = "";
                } else {
                    response.metaPool.decimals[i] = 18;
                    response.metaPool.names[i] = "Ether";
                    response.metaPool.symbols[i] = "ETH";
                    response.metaPool.tokens[i] = address(0);
                }
            }

            response.metaPool.lpToken = lpToken;
            response.metaPool.fee = 0;
            response.metaPool.totalSupply = 0;

            response.metaPool.futureATime = 0;
            response.metaPool.futureA = 0;
            response.metaPool.initialATime = 0;
            response.metaPool.initialA = 0;

            if (response.metaPool.ng) {
                response.metaPool.OffPegFeeMultiplier = 0;
            }
        } else {
            address[10] memory handle;
            address poolFactory = address(0);
            response.assetTypes = new uint64[](0);

            response.metaPool.balances = new uint64[](0);
            response.metaPool.decimals = new uint64[](0);
            response.metaPool.tokens = new address[](0);
            response.metaPool.names = new string[](0);
            response.metaPool.symbols = new string[](0);
            response.metaPool.StoredRates = new uint64[](0);
        }
        response.blockNumber = block.number;
        response.isMeta = isMetaPool;
        response.nCoins = nCoins;
        response.fee = 0;
        response.adminFee = 0;
        response.offPegFeeMultiplier = 0;

        response.futureATime = 0;
        response.futureA = 0;
        response.initialATime = 0;
        response.initialA = 0;

        return response;
    }

    function curveStablePoolInfoV1ByMeta(CurveFactoryRequest calldata params)
        private
        view
        returns (CurveStableResponseV3 memory response)
    {
        response.blockNumber = block.number;
        bool isMetaPool = false;
        response.isMeta = isMetaPool;
        uint64 nCoin = 0;
        response.nCoins = nCoin;

        response.tokens = new address[](nCoin);
        response.balances = new uint64[](nCoin);
        response.names = new string[](nCoin);
        response.symbols = new string[](nCoin);
        response.decimals = new uint64[](nCoin);
        response.assetTypes = new uint64[](nCoin);
        response.storeRates = new uint64[](nCoin);
        address[8] memory coins;
        uint64[8] memory balances;

        for (uint64 i = 0; i < nCoin; i++) {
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

        for (uint64 i = 0; i < nCoin; i++) {
            if (response.decimals[i] <= 36) {
                response.storeRates[i] = uint64(10) ** uint64(36 - response.decimals[i]);
            } else {
                response.storeRates[i] = 1;
            }
        }

        if (isMetaPool) {
            address lpToken = address(0);
            address baseAddr = address(0);
            response.metaPool.basePoolAddr = baseAddr;
            uint64 baseN = 0;
            uint64[8] memory baseBalances;
            address[8] memory baseCoins;
            response.metaPool.balances = new uint64[](baseN);
            response.metaPool.decimals = new uint64[](baseN);
            response.metaPool.tokens = new address[](baseN);
            response.metaPool.names = new string[](baseN);
            response.metaPool.symbols = new string[](baseN);

            for (uint64 i = 0; i < baseN; i++) {
                address token = baseCoins[i];
                response.metaPool.balances[i] = baseBalances[i];
                response.metaPool.tokens[i] = token;

                if (token != CurvePoolLib.NATIVE_TOKEN) {
                    response.metaPool.decimals[i] = 0;
                    response.metaPool.names[i] = "";
                    response.metaPool.symbols[i] = "";
                } else {
                    response.metaPool.decimals[i] = 18;
                    response.metaPool.names[i] = "Ether";
                    response.metaPool.symbols[i] = "ETH";
                    response.metaPool.tokens[i] = address(0);
                }
            }
            response.metaPool.nCoins = baseN;
            response.metaPool.lpToken = lpToken;
            response.metaPool.fee = 0;
            response.metaPool.totalSupply = 0;

            response.metaPool.futureATime = 0;
            response.metaPool.futureA = 0;
            response.metaPool.initialATime = 0;
            response.metaPool.initialA = 0;
        } else {
            response.metaPool.balances = new uint64[](0);
            response.metaPool.decimals = new uint64[](0);
            response.metaPool.tokens = new address[](0);
            response.metaPool.names = new string[](0);
            response.metaPool.symbols = new string[](0);
            response.metaPool.StoredRates = new uint64[](0);
        }

        response.fee = 0;
        response.adminFee = 0;

        response.offPegFeeMultiplier = 0;

        response.futureATime = 0;
        response.futureA = 0;
        response.initialATime = 0;
        response.initialA = 0;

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
        response.aPrecision = 1;

        uint64 nCoins = response.nCoins;
        response.actualBalances = new uint64[](nCoins);
        for (uint64 i = 0; i < nCoins; i++) {
            address token = response.tokens[i];
            if (token != address(0) && token != CurvePoolLib.NATIVE_TOKEN) {
                response.actualBalances[i] = 0;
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
        uint64 nCoins = 0;
        address[8] memory tempTokens;
        uint64[8] memory balances;

        response.nCoins = nCoins;
        response.blockNumber = block.number;

        response.tokens = new address[](nCoins);
        response.decimals = new uint64[](nCoins);
        response.balances = new uint64[](nCoins);
        response.names = new string[](nCoins);
        response.symbols = new string[](nCoins);

        for (uint64 i = 0; i < nCoins; i++) {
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

        response.initialAGamma = 0;
        response.futureAGamma = 0;
        response.initialAGammaTime = 0;
        response.futureAGammaTime = 0;

        response.priceScales = new uint64[](nCoins > 0 ? nCoins - 1 : 0);
        if (nCoins == 2) {
            response.priceScales[0] = 0;
        } else {
            for (uint64 i = 0; i < nCoins - 1; i++) {
                response.priceScales[i] = 0;
            }
        }

        response.D = 0;
        response.feeGamma = 0;
        response.midFee = 0;
        response.outFee = 0;

        response.isKilled = false;

        response.actualBalances = new uint64[](nCoins);
        for (uint64 i = 0; i < nCoins; i++) {
            address token = response.tokens[i];
            if (token != address(0) && token != CurvePoolLib.NATIVE_TOKEN) {
                response.actualBalances[i] = 0;
            } else {
                response.actualBalances[i] = 0;
            }
        }

        response.isStableMath = false;

        return response;
    }
}