// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.13;

import {CurveFactoryRequest, Dex} from "../../types/request.sol";
import {CurveStableResponseV3, CurveCryptoResponseV2} from "../../types/response.sol";
import {ERC20} from "openzeppelin-contracts/contracts/token/ERC20/ERC20.sol";
import {CurveStablePool} from "../../abis/curve_stable_pool.sol";
import {CurveStableFactory} from "../../abis/curve_stable_factory.sol";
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
        bool isMetaPool = CurvePoolLib.isMeta(metaRegistryAddr, poolAddr);
        uint256 nCoins = CurvePoolLib.getNCoins(metaRegistryAddr, poolAddr);
        address[8] memory coins = CurvePoolLib.getCoins(metaRegistryAddr, poolAddr);
        uint256[8] memory balances = CurvePoolLib.getBalances(metaRegistryAddr, poolAddr);
        uint256[] memory rates = CurveStablePool(poolAddr).stored_rates();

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
            address lpToken = CurvePoolLib.getLpToken(metaRegistryAddr, poolAddr);
            address baseAddr = CurvePoolLib.getBasePool(metaRegistryAddr, poolAddr);
            response.metaPool.basePoolAddr = baseAddr;

            uint256 baseN = CurvePoolLib.getNCoins(metaRegistryAddr, baseAddr);
            response.metaPool.nCoins = baseN;

            address[8] memory baseCoins = CurvePoolLib.getCoins(metaRegistryAddr, baseAddr);
            uint256[8] memory baseBalances = CurvePoolLib.getBalances(metaRegistryAddr, baseAddr);

            response.metaPool.ng = false;
            (bool dmaSuccess, bytes memory dmaData) = CurvePoolLib.staticCall(baseAddr, "D_ma_time()");
            if (dmaSuccess && dmaData.length == 32) {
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
                    ERC20 tokenContract = ERC20(token);
                    response.metaPool.decimals[i] = uint256(tokenContract.decimals());
                    response.metaPool.names[i] = tokenContract.name();
                    response.metaPool.symbols[i] = tokenContract.symbol();
                } else {
                    response.metaPool.decimals[i] = 18;
                    response.metaPool.names[i] = "Ether";
                    response.metaPool.symbols[i] = "ETH";
                    response.metaPool.tokens[i] = address(0);
                }
            }

            response.metaPool.lpToken = lpToken;
            response.metaPool.fee = CurveStablePool(baseAddr).fee();
            response.metaPool.totalSupply = ERC20(lpToken).totalSupply();

            (bool fatSuccess, bytes memory fatData) = CurvePoolLib.staticCall(baseAddr, "future_A_time()");
            if (fatSuccess && fatData.length == 32) {
                response.metaPool.futureATime = abi.decode(fatData, (uint256));
            } else {
                response.metaPool.futureATime = 0;
            }

            (bool faSuccess, bytes memory faData) = CurvePoolLib.staticCall(baseAddr, "future_A()");
            if (faSuccess && faData.length == 32) {
                response.metaPool.futureA = abi.decode(faData, (uint256));
            } else {
                response.metaPool.futureA = 0;
            }

            (bool iatSuccess, bytes memory iatData) = CurvePoolLib.staticCall(baseAddr, "initial_A_time()");
            if (iatSuccess && iatData.length == 32) {
                response.metaPool.initialATime = abi.decode(iatData, (uint256));
            } else {
                response.metaPool.initialATime = 0;
            }

            (bool iaSuccess, bytes memory iaData) = CurvePoolLib.staticCall(baseAddr, "initial_A()");
            if (iaSuccess && iaData.length == 32) {
                response.metaPool.initialA = abi.decode(iaData, (uint256));
            } else {
                response.metaPool.initialA = 0;
            }

            if (response.metaPool.ng) {
                response.metaPool.StoredRates = CurveStablePool(baseAddr).stored_rates();
                response.metaPool.OffPegFeeMultiplier = CurveStablePool(baseAddr).offpeg_fee_multiplier();
            }
        } else {
            address[10] memory handle = CurvePoolLib.getRegistryHandlersFromPool(metaRegistryAddr, poolAddr);
            address poolFactory = CurvePoolLib.getBaseRegistry(metaRegistryAddr, handle[0]);
            response.assetTypes = CurveStableFactory(poolFactory).get_pool_asset_types(poolAddr);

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
        response.fee = CurveStablePool(poolAddr).fee();
        response.adminFee = CurveStablePool(poolAddr).admin_fee();
        response.offPegFeeMultiplier = CurveStablePool(poolAddr).offpeg_fee_multiplier();

        (bool fatSuccess, bytes memory fatData) = CurvePoolLib.staticCall(poolAddr, "future_A_time()");
        if (fatSuccess && fatData.length == 32) {
            response.futureATime = abi.decode(fatData, (uint256));
        } else {
            response.futureATime = 0;
        }

        (bool faSuccess, bytes memory faData) = CurvePoolLib.staticCall(poolAddr, "future_A()");
        if (faSuccess && faData.length == 32) {
            response.futureA = abi.decode(faData, (uint256));
        } else {
            response.futureA = 0;
        }

        (bool iatSuccess, bytes memory iatData) = CurvePoolLib.staticCall(poolAddr, "initial_A_time()");
        if (iatSuccess && iatData.length == 32) {
            response.initialATime = abi.decode(iatData, (uint256));
        } else {
            response.initialATime = 0;
        }

        (bool iaSuccess, bytes memory iaData) = CurvePoolLib.staticCall(poolAddr, "initial_A()");
        if (iaSuccess && iaData.length == 32) {
            response.initialA = abi.decode(iaData, (uint256));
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
        bool isMetaPool = CurvePoolLib.isMeta(metaRegistryAddr, poolAddr);
        response.isMeta = isMetaPool;
        uint256 nCoin = CurvePoolLib.getNCoins(metaRegistryAddr, poolAddr);
        response.nCoins = nCoin;

        response.tokens = new address[](nCoin);
        response.balances = new uint256[](nCoin);
        response.names = new string[](nCoin);
        response.symbols = new string[](nCoin);
        response.decimals = new uint256[](nCoin);
        response.assetTypes = new uint256[](nCoin);
        response.storeRates = new uint256[](nCoin);
        address[8] memory coins = CurvePoolLib.getCoins(metaRegistryAddr, poolAddr);
        uint256[8] memory balances = CurvePoolLib.getBalances(metaRegistryAddr, poolAddr);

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
        (bool success, bytes memory result) = CurvePoolLib.staticCall(poolAddr, callData);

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
            address lpToken = CurvePoolLib.getLpToken(metaRegistryAddr, poolAddr);
            address baseAddr = CurvePoolLib.getBasePool(metaRegistryAddr, poolAddr);
            response.metaPool.basePoolAddr = baseAddr;
            uint256 baseN = CurvePoolLib.getNCoins(metaRegistryAddr, baseAddr);
            uint256[8] memory baseBalances = CurvePoolLib.getBalances(metaRegistryAddr, baseAddr);
            address[8] memory baseCoins = CurvePoolLib.getCoins(metaRegistryAddr, baseAddr);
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
                    ERC20 tokenContract = ERC20(token);
                    response.metaPool.decimals[i] = uint256(tokenContract.decimals());
                    response.metaPool.names[i] = tokenContract.name();
                    response.metaPool.symbols[i] = tokenContract.symbol();
                } else {
                    response.metaPool.decimals[i] = 18;
                    response.metaPool.names[i] = "Ether";
                    response.metaPool.symbols[i] = "ETH";
                    response.metaPool.tokens[i] = address(0);
                }
            }
            response.metaPool.nCoins = baseN;
            response.metaPool.lpToken = lpToken;
            response.metaPool.fee = CurveStablePool(baseAddr).fee();
            response.metaPool.totalSupply = ERC20(lpToken).totalSupply();

            (bool fatSuccess, bytes memory fatData) = CurvePoolLib.staticCall(baseAddr, "future_A_time()");
            if (fatSuccess && fatData.length == 32) {
                response.metaPool.futureATime = abi.decode(fatData, (uint256));
            } else {
                response.metaPool.futureATime = 0;
            }

            (bool faSuccess, bytes memory faData) = CurvePoolLib.staticCall(baseAddr, "future_A()");
            if (faSuccess && faData.length == 32) {
                response.metaPool.futureA = abi.decode(faData, (uint256));
            } else {
                response.metaPool.futureA = 0;
            }

            (bool iatSuccess, bytes memory iatData) = CurvePoolLib.staticCall(baseAddr, "initial_A_time()");
            if (iatSuccess && iatData.length == 32) {
                response.metaPool.initialATime = abi.decode(iatData, (uint256));
            } else {
                response.metaPool.initialATime = 0;
            }

            (bool iaSuccess, bytes memory iaData) = CurvePoolLib.staticCall(baseAddr, "initial_A()");
            if (iaSuccess && iaData.length == 32) {
                response.metaPool.initialA = abi.decode(iaData, (uint256));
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

        response.fee = CurveStablePool(poolAddr).fee();
        response.adminFee = CurveStablePool(poolAddr).admin_fee();

        (bool ofpSuccess, bytes memory ofpData) = CurvePoolLib.staticCall(poolAddr, "offpeg_fee_multiplier()");
        if (ofpSuccess && ofpData.length == 32) {
            response.offPegFeeMultiplier = abi.decode(ofpData, (uint256));
        } else {
            response.offPegFeeMultiplier = 0;
        }

        (bool fatSuccess, bytes memory fatData) = CurvePoolLib.staticCall(poolAddr, "future_A_time()");
        if (fatSuccess && fatData.length == 32) {
            response.futureATime = abi.decode(fatData, (uint256));
        } else {
            response.futureATime = 0;
        }

        (bool faSuccess, bytes memory faData) = CurvePoolLib.staticCall(poolAddr, "future_A()");
        if (faSuccess && faData.length == 32) {
            response.futureA = abi.decode(faData, (uint256));
        } else {
            response.futureA = 0;
        }

        (bool iatSuccess, bytes memory iatData) = CurvePoolLib.staticCall(poolAddr, "initial_A_time()");
        if (iatSuccess && iatData.length == 32) {
            response.initialATime = abi.decode(iatData, (uint256));
        } else {
            response.initialATime = 0;
        }

        (bool iaSuccess, bytes memory iaData) = CurvePoolLib.staticCall(poolAddr, "initial_A()");
        if (iaSuccess && iaData.length == 32) {
            response.initialA = abi.decode(iaData, (uint256));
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
        (bool apSuccess, bytes memory apData) = CurvePoolLib.staticCall(poolAddr, "A_precise()");
        if (apSuccess && apData.length == 32) {
            uint256 aPrecise = abi.decode(apData, (uint256));
            (bool aSuccess, bytes memory aData) = CurvePoolLib.staticCall(poolAddr, "A()");
            if (aSuccess && aData.length == 32) {
                uint256 a = abi.decode(aData, (uint256));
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
                ERC20 tokenContract = ERC20(token);
                response.actualBalances[i] = tokenContract.balanceOf(poolAddr);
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
        uint256 nCoins = CurvePoolLib.getNCoins(metaRegistryAddr, poolAddr);
        address[8] memory tempTokens = CurvePoolLib.getCoins(metaRegistryAddr, poolAddr);
        uint256[8] memory balances = CurvePoolLib.getBalances(metaRegistryAddr, poolAddr);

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

        response.initialAGamma = CurveCryptoPool(poolAddr).initial_A_gamma();
        response.futureAGamma = CurveCryptoPool(poolAddr).future_A_gamma();
        response.initialAGammaTime = CurveCryptoPool(poolAddr).initial_A_gamma_time();
        response.futureAGammaTime = CurveCryptoPool(poolAddr).future_A_gamma_time();

        response.priceScales = new uint256[](nCoins - 1);
        if (nCoins == 2) {
            response.priceScales[0] = CurveCryptoPool(poolAddr).price_scale();
        } else {
            for (uint256 i = 0; i < nCoins - 1; i++) {
                response.priceScales[i] = CurveCryptoPool(poolAddr).price_scale(i);
            }
        }

        response.D = CurveCryptoPool(poolAddr).D();
        response.feeGamma = CurveCryptoPool(poolAddr).fee_gamma();
        response.midFee = CurveCryptoPool(poolAddr).mid_fee();
        response.outFee = CurveCryptoPool(poolAddr).out_fee();

        response.isKilled = false;
        if (params.dex == Dex.CURVE_CRYPTO) {
            (bool success, bytes memory data) = CurvePoolLib.staticCall(poolAddr, "is_killed()");
            if (success && data.length == 32) {
                response.isKilled = abi.decode(data, (bool));
            }
        }

        response.actualBalances = new uint256[](nCoins);
        for (uint256 i = 0; i < nCoins; i++) {
            address token = response.tokens[i];
            if (token != address(0) && token != CurvePoolLib.NATIVE_TOKEN) {
                ERC20 tokenContract = ERC20(token);
                response.actualBalances[i] = tokenContract.balanceOf(poolAddr);
            } else {
                response.actualBalances[i] = 0;
            }
        }

        response.isStableMath = false;
        if (nCoins == 2) {
            (bool mathSuccess, bytes memory mathData) = CurvePoolLib.staticCall(poolAddr, "MATH()");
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
                    (bool newtonSuccess,) = CurvePoolLib.staticCall(mathAddr, probeInput);
                    response.isStableMath = !newtonSuccess;
                }
            }
        }

        return response;
    }
}